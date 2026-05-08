-- Smart Parking Slot Rental & Availability Platform schema
CREATE TYPE public.app_role AS ENUM ('admin', 'owner', 'driver');
CREATE TYPE public.vehicle_type AS ENUM ('two_wheeler', 'four_wheeler');
CREATE TYPE public.owner_verification_status AS ENUM ('not_applied', 'pending', 'verified', 'rejected');
CREATE TYPE public.booking_status AS ENUM ('pending', 'confirmed', 'completed', 'cancelled', 'rejected');
CREATE TYPE public.pricing_unit AS ENUM ('hourly', 'daily', 'monthly');
CREATE TYPE public.notification_type AS ENUM ('booking_confirmation', 'booking_status', 'owner_verification', 'system');
CREATE TYPE public.dispute_status AS ENUM ('open', 'under_review', 'resolved', 'closed');

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TABLE public.profiles (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  full_name TEXT NOT NULL CHECK (char_length(full_name) BETWEEN 2 AND 120),
  phone TEXT CHECK (phone IS NULL OR char_length(phone) <= 30),
  default_vehicle_type public.vehicle_type,
  owner_verification_status public.owner_verification_status NOT NULL DEFAULT 'not_applied',
  owner_verification_notes TEXT CHECK (owner_verification_notes IS NULL OR char_length(owner_verification_notes) <= 1000),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.user_roles (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  role public.app_role NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, role)
);

CREATE OR REPLACE FUNCTION public.has_role(_user_id UUID, _role public.app_role)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles
    WHERE user_id = _user_id
      AND role = _role
  );
$$;

CREATE TABLE public.locations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL CHECK (char_length(name) BETWEEN 2 AND 160),
  city TEXT NOT NULL CHECK (char_length(city) BETWEEN 2 AND 120),
  latitude DOUBLE PRECISION NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude DOUBLE PRECISION NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.parking_slots (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  owner_id UUID NOT NULL,
  location_id UUID REFERENCES public.locations(id) ON DELETE SET NULL,
  location_name TEXT NOT NULL CHECK (char_length(location_name) BETWEEN 2 AND 180),
  address TEXT NOT NULL CHECK (char_length(address) BETWEEN 5 AND 500),
  city TEXT NOT NULL CHECK (char_length(city) BETWEEN 2 AND 120),
  latitude DOUBLE PRECISION NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude DOUBLE PRECISION NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  slot_count INTEGER NOT NULL DEFAULT 1 CHECK (slot_count BETWEEN 1 AND 500),
  vehicle_types public.vehicle_type[] NOT NULL DEFAULT ARRAY['four_wheeler']::public.vehicle_type[],
  hourly_rate NUMERIC(10,2) CHECK (hourly_rate IS NULL OR hourly_rate >= 0),
  daily_rate NUMERIC(10,2) CHECK (daily_rate IS NULL OR daily_rate >= 0),
  monthly_rate NUMERIC(10,2) CHECK (monthly_rate IS NULL OR monthly_rate >= 0),
  pricing_rules JSONB NOT NULL DEFAULT '{}'::jsonb,
  availability_schedule JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_verified BOOLEAN NOT NULL DEFAULT false,
  auto_approve BOOLEAN NOT NULL DEFAULT false,
  description TEXT CHECK (description IS NULL OR char_length(description) <= 1500),
  amenities TEXT[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.parking_slot_photos (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  slot_id UUID NOT NULL REFERENCES public.parking_slots(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL CHECK (char_length(image_url) <= 1000),
  alt_text TEXT CHECK (alt_text IS NULL OR char_length(alt_text) <= 180),
  display_order INTEGER NOT NULL DEFAULT 0 CHECK (display_order >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.slot_blocks (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  slot_id UUID NOT NULL REFERENCES public.parking_slots(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL,
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  reason TEXT CHECK (reason IS NULL OR char_length(reason) <= 300),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.bookings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  slot_id UUID NOT NULL REFERENCES public.parking_slots(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL,
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  vehicle_type public.vehicle_type NOT NULL,
  status public.booking_status NOT NULL DEFAULT 'pending',
  total_price NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (total_price >= 0),
  pricing_unit public.pricing_unit NOT NULL DEFAULT 'hourly',
  vehicle_plate TEXT CHECK (vehicle_plate IS NULL OR char_length(vehicle_plate) <= 30),
  payment_status TEXT NOT NULL DEFAULT 'not_required' CHECK (char_length(payment_status) <= 40),
  payment_reference TEXT CHECK (payment_reference IS NULL OR char_length(payment_reference) <= 160),
  cancellation_reason TEXT CHECK (cancellation_reason IS NULL OR char_length(cancellation_reason) <= 500),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.notifications (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  type public.notification_type NOT NULL,
  title TEXT NOT NULL CHECK (char_length(title) BETWEEN 2 AND 160),
  message TEXT NOT NULL CHECK (char_length(message) BETWEEN 2 AND 1000),
  related_booking_id UUID REFERENCES public.bookings(id) ON DELETE SET NULL,
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.disputes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  booking_id UUID NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
  opened_by UUID NOT NULL,
  status public.dispute_status NOT NULL DEFAULT 'open',
  reason TEXT NOT NULL CHECK (char_length(reason) BETWEEN 5 AND 1000),
  resolution TEXT CHECK (resolution IS NULL OR char_length(resolution) <= 1000),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.report_snapshots (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  generated_by UUID NOT NULL,
  report_type TEXT NOT NULL CHECK (char_length(report_type) BETWEEN 2 AND 80),
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  metrics JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION public.validate_booking_window()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF NEW.ends_at <= NEW.starts_at THEN
    RAISE EXCEPTION 'Booking end time must be after start time';
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.validate_slot_block_window()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF NEW.ends_at <= NEW.starts_at THEN
    RAISE EXCEPTION 'Blocked end time must be after start time';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_locations_updated_at BEFORE UPDATE ON public.locations FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_parking_slots_updated_at BEFORE UPDATE ON public.parking_slots FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_bookings_updated_at BEFORE UPDATE ON public.bookings FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER update_disputes_updated_at BEFORE UPDATE ON public.disputes FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER validate_bookings_window BEFORE INSERT OR UPDATE ON public.bookings FOR EACH ROW EXECUTE FUNCTION public.validate_booking_window();
CREATE TRIGGER validate_slot_blocks_window BEFORE INSERT OR UPDATE ON public.slot_blocks FOR EACH ROW EXECUTE FUNCTION public.validate_slot_block_window();

CREATE INDEX idx_profiles_user_id ON public.profiles(user_id);
CREATE INDEX idx_user_roles_user_id_role ON public.user_roles(user_id, role);
CREATE INDEX idx_locations_city ON public.locations(city);
CREATE INDEX idx_parking_slots_geo ON public.parking_slots(latitude, longitude);
CREATE INDEX idx_parking_slots_city_verified ON public.parking_slots(city, is_verified);
CREATE INDEX idx_parking_slots_owner_id ON public.parking_slots(owner_id);
CREATE INDEX idx_parking_slots_vehicle_types ON public.parking_slots USING GIN(vehicle_types);
CREATE INDEX idx_parking_slot_photos_slot_id ON public.parking_slot_photos(slot_id);
CREATE INDEX idx_slot_blocks_slot_time ON public.slot_blocks(slot_id, starts_at, ends_at);
CREATE INDEX idx_bookings_user_id ON public.bookings(user_id);
CREATE INDEX idx_bookings_slot_time ON public.bookings(slot_id, starts_at, ends_at);
CREATE INDEX idx_bookings_owner_id ON public.bookings(owner_id);
CREATE INDEX idx_bookings_status ON public.bookings(status);
CREATE INDEX idx_notifications_user_read ON public.notifications(user_id, read_at);
CREATE INDEX idx_disputes_status ON public.disputes(status);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parking_slots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parking_slot_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.slot_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.disputes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.report_snapshots ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own profile"
ON public.profiles FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Users can create their own profile"
ON public.profiles FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own profile or admins can manage profiles"
ON public.profiles FOR UPDATE TO authenticated
USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'))
WITH CHECK (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Admins can manage user roles"
ON public.user_roles FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'admin'))
WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Users can view their own roles"
ON public.user_roles FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Anyone can view locations"
ON public.locations FOR SELECT
USING (true);

CREATE POLICY "Admins can manage locations"
ON public.locations FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'admin'))
WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Anyone can view verified parking slots"
ON public.parking_slots FOR SELECT
USING (is_verified = true OR auth.uid() = owner_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Owners can create parking slots"
ON public.parking_slots FOR INSERT TO authenticated
WITH CHECK (auth.uid() = owner_id AND public.has_role(auth.uid(), 'owner'));

CREATE POLICY "Owners can update their slots or admins can verify"
ON public.parking_slots FOR UPDATE TO authenticated
USING (auth.uid() = owner_id OR public.has_role(auth.uid(), 'admin'))
WITH CHECK (auth.uid() = owner_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Owners and admins can remove parking slots"
ON public.parking_slots FOR DELETE TO authenticated
USING (auth.uid() = owner_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Photos follow parking slot visibility"
ON public.parking_slot_photos FOR SELECT
USING (EXISTS (
  SELECT 1 FROM public.parking_slots ps
  WHERE ps.id = parking_slot_photos.slot_id
    AND (ps.is_verified = true OR ps.owner_id = auth.uid() OR public.has_role(auth.uid(), 'admin'))
));

CREATE POLICY "Owners can manage slot photos"
ON public.parking_slot_photos FOR ALL TO authenticated
USING (EXISTS (SELECT 1 FROM public.parking_slots ps WHERE ps.id = parking_slot_photos.slot_id AND (ps.owner_id = auth.uid() OR public.has_role(auth.uid(), 'admin'))))
WITH CHECK (EXISTS (SELECT 1 FROM public.parking_slots ps WHERE ps.id = parking_slot_photos.slot_id AND (ps.owner_id = auth.uid() OR public.has_role(auth.uid(), 'admin'))));

CREATE POLICY "Owners and admins can view blocked times"
ON public.slot_blocks FOR SELECT TO authenticated
USING (owner_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Owners can manage blocked times"
ON public.slot_blocks FOR ALL TO authenticated
USING (owner_id = auth.uid() OR public.has_role(auth.uid(), 'admin'))
WITH CHECK (owner_id = auth.uid() OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Drivers can create their own bookings"
ON public.bookings FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id AND EXISTS (SELECT 1 FROM public.parking_slots ps WHERE ps.id = slot_id AND ps.is_verified = true));

CREATE POLICY "Booking participants and admins can view bookings"
ON public.bookings FOR SELECT TO authenticated
USING (auth.uid() = user_id OR auth.uid() = owner_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Booking participants and admins can update bookings"
ON public.bookings FOR UPDATE TO authenticated
USING (auth.uid() = user_id OR auth.uid() = owner_id OR public.has_role(auth.uid(), 'admin'))
WITH CHECK (auth.uid() = user_id OR auth.uid() = owner_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Admins can remove bookings"
ON public.bookings FOR DELETE TO authenticated
USING (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Users can view their notifications"
ON public.notifications FOR SELECT TO authenticated
USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Users can update their notifications"
ON public.notifications FOR UPDATE TO authenticated
USING (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'))
WITH CHECK (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "System participants can create notifications"
ON public.notifications FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id OR public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Booking participants and admins can view disputes"
ON public.disputes FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'admin') OR EXISTS (
  SELECT 1 FROM public.bookings b
  WHERE b.id = disputes.booking_id
    AND (b.user_id = auth.uid() OR b.owner_id = auth.uid())
));

CREATE POLICY "Booking participants can open disputes"
ON public.disputes FOR INSERT TO authenticated
WITH CHECK (opened_by = auth.uid() AND EXISTS (
  SELECT 1 FROM public.bookings b
  WHERE b.id = booking_id
    AND (b.user_id = auth.uid() OR b.owner_id = auth.uid())
));

CREATE POLICY "Admins can manage disputes"
ON public.disputes FOR UPDATE TO authenticated
USING (public.has_role(auth.uid(), 'admin'))
WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Admins can view report snapshots"
ON public.report_snapshots FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Admins can create report snapshots"
ON public.report_snapshots FOR INSERT TO authenticated
WITH CHECK (public.has_role(auth.uid(), 'admin'));

INSERT INTO storage.buckets (id, name, public)
VALUES ('parking-photos', 'parking-photos', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "Parking photos are publicly accessible"
ON storage.objects FOR SELECT
USING (bucket_id = 'parking-photos');

CREATE POLICY "Signed in users can upload parking photos"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'parking-photos');

CREATE POLICY "Signed in users can update parking photos"
ON storage.objects FOR UPDATE TO authenticated
USING (bucket_id = 'parking-photos')
WITH CHECK (bucket_id = 'parking-photos');

CREATE POLICY "Signed in users can delete parking photos"
ON storage.objects FOR DELETE TO authenticated
USING (bucket_id = 'parking-photos');