-- PackZone — à exécuter UNE FOIS dans Supabase → SQL Editor si vous avez déjà installé schema.sql.
-- (Facultatif : le thème et l'e-mail fonctionnent aussi sans ce script ; il remplit seulement les
--  champs de l'administration à l'avance.)

-- Thème du site (modifiable ensuite dans Administration → Thème). Ne remplace rien d'existant.
insert into public.parametres (cle, valeur) values
  ('theme', 'bleu'),
  ('theme_couleur', '#2563D8')
on conflict (cle) do nothing;

-- E-mail de contact public : renseigné seulement s'il était vide.
insert into public.parametres (cle, valeur) values ('email', 'azizghoul153@gmail.com')
on conflict (cle) do update set valeur = excluded.valeur
  where public.parametres.valeur = '';
