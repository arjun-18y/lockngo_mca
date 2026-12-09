-- Reserve an available locker and create the booking in one transaction.
CREATE OR REPLACE FUNCTION public.reserve_locker_booking(
  p_station_id UUID,
  p_locker_size TEXT,
  p_start_time TIMESTAMPTZ,
  p_end_time TIMESTAMPTZ,
  p_duration_type TEXT,
  p_amount NUMERIC,
  p_pin_code TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_locker public.lockers%ROWTYPE;
  v_booking public.bookings%ROWTYPE;
  v_locker_size TEXT := lower(trim(COALESCE(p_locker_size, '')));
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF p_station_id IS NULL THEN
    RAISE EXCEPTION 'Station is required';
  END IF;

  IF v_locker_size = '' THEN
    RAISE EXCEPTION 'Locker size is required';
  END IF;

  IF p_start_time IS NULL OR p_end_time IS NULL OR p_end_time <= p_start_time THEN
    RAISE EXCEPTION 'Invalid booking time range';
  END IF;

  IF p_duration_type NOT IN ('hourly', 'daily') THEN
    RAISE EXCEPTION 'Invalid duration type';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Amount must be greater than zero';
  END IF;

  IF p_pin_code IS NULL OR length(trim(p_pin_code)) < 4 THEN
    RAISE EXCEPTION 'Invalid PIN code';
  END IF;

  SELECT *
  INTO v_locker
  FROM public.lockers
  WHERE station_id = p_station_id
    AND size = v_locker_size
    AND status = 'available'
  ORDER BY created_at, locker_number
  FOR UPDATE SKIP LOCKED
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No lockers available for selected size. Please try another size.';
  END IF;

  INSERT INTO public.bookings (
    user_id,
    station_id,
    locker_id,
    start_time,
    end_time,
    duration_type,
    amount,
    payment_status,
    booking_status,
    pin_code
  )
  VALUES (
    v_user_id,
    p_station_id,
    v_locker.id,
    p_start_time,
    p_end_time,
    p_duration_type,
    p_amount,
    'completed',
    'active',
    trim(p_pin_code)
  )
  RETURNING *
  INTO v_booking;

  UPDATE public.lockers
  SET
    status = 'booked',
    current_booking_id = v_booking.id,
    updated_at = now()
  WHERE id = v_locker.id;

  INSERT INTO public.payments (
    booking_id,
    user_id,
    amount,
    payment_method,
    status
  )
  VALUES (
    v_booking.id,
    v_user_id,
    p_amount,
    'razorpay',
    'completed'
  );

  RETURN jsonb_build_object(
    'booking_id', v_booking.id,
    'locker_id', v_locker.id,
    'locker_number', v_locker.locker_number,
    'locker_size', v_locker.size,
    'amount', v_booking.amount,
    'payment_status', v_booking.payment_status,
    'booking_status', v_booking.booking_status
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.reserve_locker_booking(UUID, TEXT, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, NUMERIC, TEXT) TO authenticated;
