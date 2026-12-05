-- Seed global categories (matches your Profile screen + Bills/Income/Savings/Debt)
INSERT INTO public.categories (user_id, name, category_type, icon_name) VALUES
(NULL, 'Food',      'expense', 'restaurant'),
(NULL, 'Transport', 'expense', 'directions_car'),
(NULL, 'Health',    'expense', 'medical_services'),
(NULL, 'Fun',       'expense', 'sports_esports'),
(NULL, 'Shopping',  'expense', 'shopping_bag'),
(NULL, 'Bills',     'expense', 'receipt_long'),
(NULL, 'Income',    'income',  'payments'),
(NULL, 'Savings',   'savings', 'savings'),
(NULL, 'Debt',      'debt',    'handshake')
ON CONFLICT DO NOTHING;

-- Seed sample Egyptian public holidays (for Analytics Holiday bucket)
INSERT INTO public.public_holidays (holiday_date, name) VALUES
-- ==================== 2026 ====================
-- National, Cultural & Coptic Holidays
('2026-01-01', 'New Year''s Day'),
('2026-01-07', 'Coptic Christmas'),
('2026-01-25', 'Revolution Day & National Police Day'),
('2026-04-12', 'Coptic Easter Sunday'),
('2026-04-13', 'Sham El-Nessim'),
('2026-04-25', 'Sinai Liberation Day'),
('2026-05-01', 'Labour Day'),
('2026-06-30', 'June 30 Revolution'),
('2026-07-23', 'July 23 Revolution'),
('2026-10-06', 'Armed Forces Day'),

-- Islamic Holidays (2026)
('2026-03-19', 'Eid al-Fitr (Day 1)'),
('2026-03-20', 'Eid al-Fitr (Day 2)'),
('2026-03-21', 'Eid al-Fitr (Day 3)'),
('2026-03-22', 'Eid al-Fitr Holiday'),
('2026-05-26', 'Arafat Day (Waqfat Arafat)'),
('2026-05-27', 'Eid al-Adha (Day 1)'),
('2026-05-28', 'Eid al-Adha (Day 2)'),
('2026-05-29', 'Eid al-Adha (Day 3)'),
('2026-05-30', 'Eid al-Adha (Day 4)'),
('2026-06-18', 'Islamic New Year (Hijri New Year)'),
('2026-08-27', 'Prophet Muhammad''s Birthday (Mawlid al-Nabi)'),

-- ==================== 2027 ====================
-- National, Cultural & Coptic Holidays
('2027-01-01', 'New Year''s Day'),
('2027-01-07', 'Coptic Christmas'),
('2027-01-25', 'Revolution Day & National Police Day'),
('2027-04-25', 'Sinai Liberation Day'),
('2027-05-01', 'Labour Day'),
('2027-05-02', 'Coptic Easter Sunday'),
('2027-05-03', 'Sham El-Nessim'),
('2027-06-30', 'June 30 Revolution'),
('2027-07-23', 'July 23 Revolution'),
('2027-10-06', 'Armed Forces Day'),

-- Islamic Holidays (2027 - Tentative lunar dates)
('2027-03-10', 'Eid al-Fitr (Day 1)'),
('2027-03-11', 'Eid al-Fitr (Day 2)'),
('2027-03-12', 'Eid al-Fitr (Day 3)'),
('2027-05-16', 'Arafat Day (Waqfat Arafat)'),
('2027-05-17', 'Eid al-Adha (Day 1)'),
('2027-05-18', 'Eid al-Adha (Day 2)'),
('2027-05-19', 'Eid al-Adha (Day 3)'),
('2027-05-20', 'Eid al-Adha (Day 4)'),
('2027-06-07', 'Islamic New Year (Hijri New Year)'),
('2027-08-15', 'Prophet Muhammad''s Birthday (Mawlid al-Nabi)')
ON CONFLICT (holiday_date) DO UPDATE SET name = EXCLUDED.name;