-- Optional taxonomy seed. Run after 0001_initial.sql.
-- It creates only the category list. Register the first account from the app
-- or from Supabase Authentication > Users; no demo password is stored here.
-- No fake ideas or reviews are inserted: discovery stays honest about real data.

insert into public.startup_categories (slug, name, description, icon, sort_order)
values
  ('EdTech', 'EdTech', 'Learning, tutoring and student tools', 'school', 1),
  ('FinTech', 'FinTech', 'Payments, banking and financial tools', 'payments', 2),
  ('Food Delivery', 'Food Delivery', 'Restaurant and grocery delivery', 'restaurant', 3),
  ('HealthTech', 'HealthTech', 'Clinical, wellness and care products', 'health_and_safety', 4),
  ('E-Commerce', 'E-Commerce', 'Marketplaces and online retail', 'shopping_bag', 5),
  ('Mobility', 'Mobility', 'Transport, navigation and logistics', 'directions_bike', 6),
  ('SaaS', 'SaaS', 'Software tools for teams and businesses', 'cloud', 7)
on conflict (slug) do update set
  name = excluded.name,
  description = excluded.description,
  icon = excluded.icon,
  sort_order = excluded.sort_order;
