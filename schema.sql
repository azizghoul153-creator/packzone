-- =====================================================================
-- PackZone — schema.sql  (projet Supabase « PackZone »)
-- À coller en entier dans SQL Editor > New query > Run.
-- Peut être relancé sans erreur.
-- =====================================================================

create schema if not exists private;   -- schéma non exposé à l'API

-- ---------- 1. Administrateurs ----------
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  cree_le timestamptz not null default now()
);
alter table public.admins enable row level security;
drop policy if exists admins_lire_soi on public.admins;
create policy admins_lire_soi on public.admins for select to authenticated
  using (user_id = (select auth.uid()));
grant select on public.admins to authenticated;   -- aucune écriture via l'API

-- ---------- 2. Produits ----------
create table if not exists public.produits (
  id text primary key,
  nom text not null check (char_length(nom) between 1 and 200),
  categorie text not null,
  icone text not null default 'box',
  prix numeric(10,3) check (prix is null or prix >= 0),
  sur_devis boolean not null default false,
  unite text not null default 'pièce',
  lot text,
  image_url text,
  resume text,
  description text,
  matiere text,
  usage text,
  formats jsonb not null default '[]'::jsonb,
  couleurs jsonb not null default '["Kraft"]'::jsonb,
  associes jsonb not null default '[]'::jsonb,
  actif boolean not null default true,
  ordre integer not null default 100,
  cree_le timestamptz not null default now()
);
alter table public.produits enable row level security;
drop policy if exists produits_public on public.produits;
create policy produits_public on public.produits for select to anon, authenticated using (actif);
drop policy if exists produits_admin_lire on public.produits;
create policy produits_admin_lire on public.produits for select to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists produits_admin_ajout on public.produits;
create policy produits_admin_ajout on public.produits for insert to authenticated
  with check (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists produits_admin_modif on public.produits;
create policy produits_admin_modif on public.produits for update to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())))
  with check (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists produits_admin_suppr on public.produits;
create policy produits_admin_suppr on public.produits for delete to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));
grant select on public.produits to anon;
grant select, insert, update, delete on public.produits to authenticated;

-- ---------- 3. Paramètres publics (WhatsApp, téléphone, e-mail, thème, livraison) ----------
-- ATTENTION : lisibles par tout le monde. Jamais de secret ici.
create table if not exists public.parametres (
  cle text primary key,
  valeur text not null default ''
);
alter table public.parametres enable row level security;
drop policy if exists parametres_public on public.parametres;
create policy parametres_public on public.parametres for select to anon, authenticated using (true);
drop policy if exists parametres_admin_ajout on public.parametres;
create policy parametres_admin_ajout on public.parametres for insert to authenticated
  with check (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists parametres_admin_modif on public.parametres;
create policy parametres_admin_modif on public.parametres for update to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())))
  with check (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists parametres_admin_suppr on public.parametres;
create policy parametres_admin_suppr on public.parametres for delete to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));
grant select on public.parametres to anon;
grant select, insert, update, delete on public.parametres to authenticated;

insert into public.parametres (cle, valeur) values
  ('whatsapp', '21626292525'),
  ('whatsapp_affichage', '+216 26 292 525'),
  ('telephone', '+216 26 292 525'),
  ('email', 'azizghoul153@gmail.com'),
  ('theme', 'bleu'), ('theme_couleur', '#2563D8'),
  ('frais_livraison', ''),
  ('annonce', ''), ('facebook', ''), ('instagram', ''), ('tiktok', ''), ('categories', '')
on conflict (cle) do nothing;

-- ---------- 4. Commandes ----------
create table if not exists public.commandes (
  id bigint generated always as identity primary key,
  ref text unique,
  user_id uuid references auth.users(id) on delete set null,
  client_nom text not null,
  client_tel text not null,
  client_email text,
  gouvernorat text,
  adresse text,
  remarque text,
  statut text not null default 'En attente de confirmation'
    check (statut in ('En attente de confirmation','Confirmée','En préparation','Expédiée','Livrée','Annulée')),
  total numeric(12,3) not null default 0,
  cree_le timestamptz not null default now()
);
create index if not exists commandes_user_idx on public.commandes (user_id);
alter table public.commandes add column if not exists mode_paiement text not null default 'livraison'
  check (mode_paiement in ('livraison','carte'));
alter table public.commandes add column if not exists statut_paiement text not null default 'à régler'
  check (statut_paiement in ('à régler','payé','remboursé'));

create table if not exists public.lignes_commande (
  id bigint generated always as identity primary key,
  commande_id bigint not null references public.commandes(id) on delete cascade,
  produit_id text,
  nom text not null,
  format text,
  couleur text,
  quantite integer not null check (quantite > 0),
  prix_unitaire numeric(10,3)
);
create index if not exists lignes_commande_idx on public.lignes_commande (commande_id);

alter table public.commandes enable row level security;
alter table public.lignes_commande enable row level security;

drop policy if exists commandes_client on public.commandes;
create policy commandes_client on public.commandes for select to authenticated
  using (user_id = (select auth.uid()));
drop policy if exists commandes_admin_lire on public.commandes;
create policy commandes_admin_lire on public.commandes for select to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists commandes_admin_modif on public.commandes;
create policy commandes_admin_modif on public.commandes for update to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())))
  with check (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists commandes_admin_suppr on public.commandes;
create policy commandes_admin_suppr on public.commandes for delete to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));

drop policy if exists lignes_client on public.lignes_commande;
create policy lignes_client on public.lignes_commande for select to authenticated
  using (exists (select 1 from public.commandes c where c.id = commande_id and c.user_id = (select auth.uid())));
drop policy if exists lignes_admin on public.lignes_commande;
create policy lignes_admin on public.lignes_commande for select to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));

grant select, delete on public.commandes to authenticated;
grant update (statut, statut_paiement) on public.commandes to authenticated;   -- l'admin ne change que les statuts
grant select on public.lignes_commande to authenticated;

-- Passer commande : la seule porte d'entrée (les prix sont recalculés ici)
drop function if exists public.creer_commande(jsonb, jsonb, text, text, text);
create or replace function public.creer_commande(
  p_client jsonb, p_articles jsonb, p_gouvernorat text, p_adresse text, p_remarque text default '', p_paiement text default 'livraison'
) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_id bigint; v_ref text; v_tot numeric := 0; a jsonb; prod public.produits%rowtype; q integer;
  v_nom text := btrim(coalesce(p_client->>'nom', ''));
  v_tel text := btrim(coalesce(p_client->>'telephone', ''));
begin
  if char_length(v_nom) not between 2 and 120 then raise exception 'Nom invalide.'; end if;
  if char_length(regexp_replace(v_tel, '\D', '', 'g')) < 8 or char_length(v_tel) > 30 then raise exception 'Numéro de téléphone invalide.'; end if;
  if char_length(btrim(coalesce(p_adresse, ''))) < 5 then raise exception 'Adresse invalide.'; end if;
  if jsonb_typeof(p_articles) <> 'array' or jsonb_array_length(p_articles) not between 1 and 50 then raise exception 'Panier invalide.'; end if;
  if coalesce(p_paiement, '') not in ('livraison', 'carte') then raise exception 'Mode de paiement invalide.'; end if;

  insert into public.commandes (user_id, client_nom, client_tel, client_email, gouvernorat, adresse, remarque, mode_paiement)
  values (auth.uid(), v_nom, v_tel, nullif(left(btrim(coalesce(p_client->>'email', '')), 200), ''),
          left(coalesce(p_gouvernorat, ''), 60), left(btrim(p_adresse), 500), left(coalesce(p_remarque, ''), 1000), p_paiement)
  returning id into v_id;

  for a in select * from jsonb_array_elements(p_articles) loop
    select * into prod from public.produits where id = a->>'productId' and actif;
    if not found then raise exception 'Un produit du panier n''est plus disponible.'; end if;
    q := coalesce((a->>'quantite')::integer, 0);
    if q < 1 or q > 100000 then raise exception 'Quantité invalide.'; end if;
    insert into public.lignes_commande (commande_id, produit_id, nom, format, couleur, quantite, prix_unitaire)
    values (v_id, prod.id, prod.nom, left(coalesce(a->>'format', ''), 120), left(coalesce(a->>'couleur', ''), 60), q,
            case when prod.sur_devis then null else prod.prix end);
    if not prod.sur_devis and prod.prix is not null then v_tot := v_tot + prod.prix * q; end if;
  end loop;

  v_ref := 'PZ-' || (1000 + v_id);
  update public.commandes set ref = v_ref, total = v_tot where id = v_id;
  return jsonb_build_object('ref', v_ref, 'date', to_char(now() at time zone 'Africa/Tunis', 'DD/MM/YYYY'), 'status', 'En attente de confirmation', 'paiement', p_paiement);
end $$;
revoke all on function public.creer_commande(jsonb, jsonb, text, text, text, text) from public;
grant execute on function public.creer_commande(jsonb, jsonb, text, text, text, text) to anon, authenticated;

-- ---------- 5. Messages de contact / demandes de devis ----------
create table if not exists public.messages (
  id bigint generated always as identity primary key,
  nom text not null check (char_length(nom) between 1 and 120),
  societe text default '',
  telephone text not null check (char_length(telephone) between 3 and 30),
  activite text default '',
  message text not null check (char_length(message) between 1 and 4000),
  lu boolean not null default false,
  cree_le timestamptz not null default now()
);
alter table public.messages enable row level security;
drop policy if exists messages_envoi on public.messages;
create policy messages_envoi on public.messages for insert to anon, authenticated
  with check (char_length(nom) between 1 and 120 and char_length(message) between 1 and 4000 and lu = false);
drop policy if exists messages_admin_lire on public.messages;
create policy messages_admin_lire on public.messages for select to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists messages_admin_modif on public.messages;
create policy messages_admin_modif on public.messages for update to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())))
  with check (exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists messages_admin_suppr on public.messages;
create policy messages_admin_suppr on public.messages for delete to authenticated
  using (exists (select 1 from public.admins where user_id = (select auth.uid())));
grant insert on public.messages to anon, authenticated;
grant select, delete on public.messages to authenticated;
grant update (lu) on public.messages to authenticated;

-- ---------- 6. Adresses des clients ----------
create table if not exists public.adresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  label text, gouvernorat text, adresse text,
  cree_le timestamptz not null default now()
);
create index if not exists adresses_user_idx on public.adresses (user_id);
alter table public.adresses enable row level security;
drop policy if exists adresses_soi_lire on public.adresses;
create policy adresses_soi_lire on public.adresses for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists adresses_soi_ajout on public.adresses;
create policy adresses_soi_ajout on public.adresses for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists adresses_soi_suppr on public.adresses;
create policy adresses_soi_suppr on public.adresses for delete to authenticated using (user_id = (select auth.uid()));
grant select, insert, delete on public.adresses to authenticated;

-- ---------- 7. Administrateur = le Gmail vérifié ----------
-- Dès que le compte azizghoul153@gmail.com a son e-mail CONFIRMÉ, il est déclaré admin.
create or replace function private.promouvoir_admin() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if lower(new.email) = 'azizghoul153@gmail.com' and new.email_confirmed_at is not null then
    insert into public.admins (user_id) values (new.id) on conflict (user_id) do nothing;
  end if;
  return new;
end $$;
revoke all on function private.promouvoir_admin() from public, anon, authenticated;
drop trigger if exists pz_promouvoir_admin on auth.users;
create trigger pz_promouvoir_admin after insert or update of email_confirmed_at on auth.users
  for each row execute function private.promouvoir_admin();
-- rattrapage si le compte existe déjà
insert into public.admins (user_id)
  select id from auth.users where lower(email) = 'azizghoul153@gmail.com' and email_confirmed_at is not null
on conflict (user_id) do nothing;

-- ---------- 8. Photos des produits (Storage) ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('produits', 'produits', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
drop policy if exists pz_images_lire on storage.objects;
create policy pz_images_lire on storage.objects for select to authenticated
  using (bucket_id = 'produits' and exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists pz_images_ajout on storage.objects;
create policy pz_images_ajout on storage.objects for insert to authenticated
  with check (bucket_id = 'produits' and exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists pz_images_modif on storage.objects;
create policy pz_images_modif on storage.objects for update to authenticated
  using (bucket_id = 'produits' and exists (select 1 from public.admins where user_id = (select auth.uid())))
  with check (bucket_id = 'produits' and exists (select 1 from public.admins where user_id = (select auth.uid())));
drop policy if exists pz_images_suppr on storage.objects;
create policy pz_images_suppr on storage.objects for delete to authenticated
  using (bucket_id = 'produits' and exists (select 1 from public.admins where user_id = (select auth.uid())));

-- ---------- 8 bis. Statistiques du tableau de bord (réservées à l'admin) ----------
create or replace function public.stats_admin(p_jours integer default 30)
returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_jours integer := least(greatest(coalesce(p_jours, 30), 1), 365);
  v_auj date := (now() at time zone 'Africa/Tunis')::date;
  v_debut date := (now() at time zone 'Africa/Tunis')::date - (least(greatest(coalesce(p_jours, 30), 1), 365) - 1);
  v_res jsonb;
begin
  if not exists (select 1 from public.admins where user_id = (select auth.uid())) then
    raise exception 'Accès réservé à l''administrateur.';
  end if;
  select jsonb_build_object(
    'jours', v_jours,
    'commandes_total', (select count(*) from public.commandes),
    'commandes_periode', (select count(*) from public.commandes where (cree_le at time zone 'Africa/Tunis')::date >= v_debut),
    'commandes_aujourdhui', (select count(*) from public.commandes where (cree_le at time zone 'Africa/Tunis')::date = v_auj),
    'a_traiter', (select count(*) from public.commandes where statut = 'En attente de confirmation'),
    'ca_total', (select coalesce(sum(total), 0) from public.commandes where statut <> 'Annulée'),
    'ca_periode', (select coalesce(sum(total), 0) from public.commandes where statut <> 'Annulée' and (cree_le at time zone 'Africa/Tunis')::date >= v_debut),
    'ca_encaisse', (select coalesce(sum(total), 0) from public.commandes where statut <> 'Annulée' and statut_paiement = 'payé'),
    'ca_a_encaisser', (select coalesce(sum(total), 0) from public.commandes where statut <> 'Annulée' and statut_paiement = 'à régler'),
    'panier_moyen', (select coalesce(round(avg(total), 3), 0) from public.commandes where statut <> 'Annulée' and total > 0),
    'clients', (select count(distinct client_tel) from public.commandes),
    'messages_non_lus', (select count(*) from public.messages where not lu),
    'produits_actifs', (select count(*) from public.produits where actif),
    'par_statut', (select coalesce(jsonb_object_agg(s.statut, s.n), '{}'::jsonb) from (select statut, count(*) as n from public.commandes group by statut) s),
    'top_produits', (select coalesce(jsonb_agg(t), '[]'::jsonb) from (
        select l.nom, sum(l.quantite)::int as quantite, coalesce(sum(l.quantite * l.prix_unitaire), 0) as ca
        from public.lignes_commande l join public.commandes c on c.id = l.commande_id
        where c.statut <> 'Annulée' group by l.nom order by sum(l.quantite) desc limit 5) t),
    'serie', (select jsonb_agg(jsonb_build_object('jour', to_char(g.d, 'YYYY-MM-DD'), 'commandes', coalesce(x.n, 0), 'ca', coalesce(x.ca, 0)) order by g.d)
        from generate_series(v_debut, v_auj, interval '1 day') as g(d)
        left join (select (cree_le at time zone 'Africa/Tunis')::date as j, count(*) as n,
                          sum(case when statut <> 'Annulée' then total else 0 end) as ca
                   from public.commandes group by 1) x on x.j = g.d::date)
  ) into v_res;
  return v_res;
end $$;
revoke all on function public.stats_admin(integer) from public, anon;
grant execute on function public.stats_admin(integer) to authenticated;

-- ---------- 9. Les 11 produits de départ ----------
insert into public.produits (id,nom,categorie,icone,prix,sur_devis,unite,lot,image_url,resume,description,matiere,usage,formats,couleurs,associes,ordre) values
('boite-cadeau-ruban','Boîte Cadeau à Ruban','Boîtes','gift',3.5,false,'pièce','Minimum 100 pièces','assets/img/produits/boite-cadeau-ruban.jpg','Une boîte élégante avec fermeture par ruban, idéale pour présenter vos cadeaux et coffrets.','Boîte cadeau en carton avec ruban décoratif. Personnalisation et formats à confirmer selon votre besoin.','Carton','Présentation de cadeaux, coffrets et articles de boutique','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,10),
('boite-mailer-carton-recycle','Boîte Mailer carton recyclé','Boîtes','mailer',0.55,false,'pièce','Quantité sur demande','assets/img/produits/boite-mailer-carton-recycle.jpg','Une boîte d’expédition en carton recyclé pour préparer vos commandes.','Boîte mailer en carton recyclé, adaptée à la préparation et à l’expédition de commandes. Dimensions et options à confirmer.','Carton recyclé','Expédition de commandes, e-commerce et coffrets','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,20),
('boite-dattes-2kg','Boîte à Dattes 2kg','Boîtes','food',2.2,false,'pièce','Quantité sur demande','assets/img/produits/boite-dattes-2kg.jpg','Une boîte de présentation conçue pour accueillir jusqu’à 2 kg de dattes.','Boîte de présentation pour dattes, capacité annoncée de 2 kg. Finition, dimensions et personnalisation à confirmer.','Carton','Conditionnement et présentation de dattes','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,30),
('etui-kraft','Étui Kraft','Sacs & pochettes','paper',1.2,false,'pièce','Quantité sur demande','assets/img/produits/etui-kraft.jpg','Un étui en papier kraft pour présenter ou protéger vos produits.','Étui kraft en papier, pratique pour le conditionnement et la présentation de petits articles. Dimensions à confirmer.','Papier kraft','Présentation et protection de petits produits','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,40),
('sac-cadeau-poignee-decoupee','Sac Cadeau Kraft à Poignée Découpée','Sacs & pochettes','bag',2,false,'pièce','Quantité sur demande','assets/img/produits/sac-cadeau-poignee-decoupee.jpg','Un sac cadeau kraft avec poignée découpée intégrée.','Sac cadeau en papier kraft avec poignée découpée. Personnalisation, grammage et dimensions à confirmer.','Papier kraft','Boutiques, cadeaux et emballage de vente','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,50),
('sac-cadeau-rabat','Sac Cadeau à Rabat','Sacs & pochettes','bag',2,false,'pièce','Quantité sur demande','assets/img/produits/sac-cadeau-rabat.jpg','Un sac cadeau en papier avec rabat de fermeture.','Sac cadeau avec rabat, pour présenter et remettre vos articles avec soin. Format et finition à confirmer.','Papier','Boutiques, cadeaux et petits articles','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,60),
('pochette-papier','Pochette Papier','Sacs & pochettes','mail',5,false,'kg','Quantité sur demande','assets/img/produits/pochette-papier.jpg','Une pochette papier simple et pratique pour emballer vos produits.','Pochette en papier pour le conditionnement et la remise de petits produits. Dimensions et options à confirmer.','Papier','Petits articles, accessoires et commandes boutique','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,70),
('porte-gobelet-kraft','Porte-gobelet Kraft','Alimentaire','cup',0.8,false,'pièce','Quantité sur demande','assets/img/produits/porte-gobelet-kraft.jpg','Un support kraft pour transporter des gobelets et boissons à emporter.','Porte-gobelet en carton kraft, conçu pour faciliter le transport de boissons. Nombre de compartiments et dimensions à confirmer.','Carton kraft','Cafés, boissons à emporter et livraison','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,80),
('block-note-personnalise','Block Note Personnalisé','Accessoires','card',3.5,false,'pièce','Quantité sur demande','assets/img/produits/block-note-personnalise.jpg','Un bloc-notes personnalisable à l’image de votre marque.','Bloc-notes personnalisable. Format, nombre de feuilles, reliure et impression à définir selon votre demande.','Papier','Bureaux, cadeaux d’entreprise et communication','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,90),
('boite-gateaux','Boîte Gâteaux','Alimentaire','food',0.15,false,'pièce','Quantité sur demande','assets/img/produits/boite-gateaux.jpg','Une boîte de présentation pour transporter et protéger vos gâteaux.','Boîte pâtissière avec fenêtre de présentation. Dimensions et compatibilité selon le gâteau à confirmer.','Carton alimentaire','Pâtisseries, gâteaux et commandes à emporter','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,100),
('sous-tarte','Sous-tarte','Alimentaire','food',0.15,false,'pièce','Quantité sur demande','assets/img/produits/sous-tarte.jpg','Un support rond pour présenter et transporter tartes et gâteaux.','Support rond pour tarte ou gâteau. Diamètre et finition à confirmer selon votre produit.','Carton alimentaire','Tartes, gâteaux et présentation pâtissière','[{"label":"Format à confirmer","dims":"Dimensions à confirmer"}]'::jsonb,'["Kraft"]'::jsonb,'[]'::jsonb,110)
on conflict (id) do nothing;
