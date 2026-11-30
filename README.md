# PackZone — Site web

Site e-commerce de packaging et de fournitures professionnelles en Tunisie.
Fondateur : **Mohamed Aziz El Ghoul**.

Site statique en **HTML / CSS / JavaScript** (aucune dépendance, aucun build).
Il fonctionne tel quel en **mode démo** : le panier, les comptes et les commandes
sont simulés dans le navigateur (localStorage) en attendant le backend.

---

## 1. Ouvrir le site

- **Le plus simple :** double-cliquez sur `index.html`.
- **Recommandé** (pour que tout se comporte comme en ligne) : lancez un petit serveur local dans ce dossier, par exemple
  - VS Code → extension *Live Server* → « Open with Live Server »
  - ou `npx serve .`
  - ou `python -m http.server 8000` puis ouvrez http://localhost:8000

## 2. Structure

```
index.html          Accueil
catalogue.html      Catalogue (filtres : ?cat=Expédition, ?cat=Packs…)
produit.html        Fiche produit (?id=cartons-expedition)
packs.html          Packs Starter / Business / Premium
panier.html         Panier + formulaire de commande
a-propos.html       À propos / fondateur
contact.html        Contact + FAQ
connexion.html      Se connecter + mot de passe oublié
inscription.html    Créer un compte
compte.html         Mon compte (commandes, adresses, informations)

assets/css/style.css   Styles (couleurs dans :root)
assets/js/data.js      Catalogue produits, prix, coordonnées  ← à compléter
assets/js/api.js       Appels au backend                       ← à connecter
assets/js/app.js       Logique du site (en-tête, panier, pages)
assets/img/            Images (favicon, photos produits à ajouter)
```

L'en-tête (menu, bouton compte, panier) et le pied de page sont générés par `app.js`
sur toutes les pages : une modification à cet endroit s'applique partout.

## 3. À compléter (contenu)

Tout se fait dans **`assets/js/data.js`** :

| Élément | Où |
|---|---|
| Prix | `price: null` → mettre un nombre en DT (ex. `12.5`). Les totaux du panier se calculent automatiquement. |
| Dimensions | `formats[].dims` (actuellement `[DIMENSIONS]`) |
| Quantité par lot | `lot` (actuellement `Lot de [QTÉ] pièces`) |
| Photos | `image: "assets/img/cartons.jpg"` (sinon une illustration s'affiche) |
| Frais de livraison | `PZ_DELIVERY_FEE` |
| WhatsApp, téléphone, e-mail, réseaux | `PZ_CONTACT` (`whatsappLink` : `https://wa.me/216XXXXXXXX`) |

Remise fidélité `[X] % … [N]e commande` : dans `compte.html`.

## 4. Connecter le backend (pour le développeur)

Tout passe par **`assets/js/api.js`**. Le reste du site n'a pas besoin d'être modifié.

1. Mettre `useMock: false`
2. Renseigner `baseUrl` (ex. `https://api.packzone.tn`)
3. Implémenter ces routes côté serveur (ou adapter les chemins dans `api.js`) :

| Fonction | Méthode & route | Corps envoyé | Réponse attendue |
|---|---|---|---|
| `login` | `POST /auth/login` | `{ identifiant, motdepasse }` | `{ user, token }` |
| `register` | `POST /auth/register` | `{ prenom, nom, email, telephone, boutique, activite, motdepasse, offres }` | `{ user, token }` |
| `logout` | `POST /auth/logout` | — | — |
| `forgotPassword` | `POST /auth/forgot-password` | `{ email }` | — |
| `createOrder` | `POST /orders` | `{ client, articles[], gouvernorat, adresse, remarque }` | `{ ref, date, status }` |
| `getOrders` | `GET /account/orders` | — | `[{ ref, date, status, gouvernorat, articles[] }]` |
| `getAddresses` | `GET /account/addresses` | — | `[{ id, label, gouvernorat, adresse }]` |
| `saveAddress` | `POST /account/addresses` | `{ label, gouvernorat, adresse }` | adresse avec `id` |
| `deleteAddress` | `DELETE /account/addresses/:id` | — | — |
| `sendContact` | `POST /contact` | `{ nom, societe, telephone, activite, message }` | — |

- `user` = `{ prenom, nom, email, telephone, boutique, activite }`
- `articles[]` = `{ productId, nom, format, couleur, quantite }`
- Le jeton est envoyé en `Authorization: Bearer <token>` (et `credentials: "include"` pour les cookies).
- En cas d'erreur, renvoyer un statut HTTP ≠ 2xx avec `{ "message": "texte lisible" }` : il s'affiche directement dans le formulaire.
- Les mots de passe ne sont **jamais** stockés côté navigateur, même en mode démo.

Le serveur doit **recalculer les prix et les totaux** à partir des `productId` :
ne jamais faire confiance aux montants envoyés par le navigateur.

Option : charger le catalogue depuis l'API (`GET /products`) et remplir `window.PZ_PRODUCTS`
avant `app.js` — le format des objets est décrit en tête de `data.js`.

## 5. Mettre en ligne

Le dossier peut être hébergé tel quel sur n'importe quel hébergement statique :
Netlify, Vercel, GitHub Pages, Cloudflare Pages, ou un hébergeur tunisien classique (FTP).

## 6. Données locales utilisées en mode démo

`pz_cart` (panier), `pz_user` et `pz_token` (session), `pz_demo_users`,
`pz_demo_orders`, `pz_demo_addresses`. Pour tout réinitialiser : vider le
stockage local du navigateur.

---

## 7. Supabase (projet « PackZone »)

Le site est branché à Supabase (comptes, commandes, messages, catalogue, photos). Sans configuration, il reste en mode démo.

1. SQL Editor : exécuter `supabase/schema.sql` (7 tables, 11 produits, bucket `produits`, règles RLS).
2. Compte administrateur : e-mail `azizghoul153@gmail.com` (déclaré admin automatiquement dès que l'e-mail est confirmé).
3. `assets/js/config.js` : coller l'URL du projet PackZone et la clé publique (jamais la clé secrète).
4. Administration : `admin.html` (commandes, produits, messages, WhatsApp). WhatsApp : 21626292525.

---

## 8. Thème du site (couleurs) — réservé à l'administrateur

1. Connectez-vous à `admin.html` avec le compte administrateur (azizghoul153@gmail.com).
2. Onglet **Thème** : choisissez une couleur prête à l'emploi (Bleu d'origine, Turquoise, Vert, Orange, Rouge, Rose, Violet, Ardoise) ou une couleur personnalisée.
3. L'aperçu du site se met à jour tout de suite ; cliquez sur **Enregistrer le thème** pour l'appliquer à tous les visiteurs.

Le thème est stocké dans la table `parametres` (clés `theme` et `theme_couleur`) : seuls les administrateurs peuvent le modifier (règles RLS), tout le monde peut le lire.
Fichiers : `assets/js/theme.js` (palette), variables de couleur dans `:root` de `assets/css/style.css`.
Déjà installé avant cette version ? Exécutez (facultatif) `supabase/ajout-theme-et-contact.sql`.

## 9. Contacts affichés sur le site

- Gmail : **azizghoul153@gmail.com** (`PZ_CONTACT.email` dans `assets/js/data.js`, ou Administration → Paramètres → E-mail public).
- Icônes Gmail, WhatsApp (26 292 525) et Instagram dans le pied de page de chaque page ; Gmail et WhatsApp aussi sur la page Contact.
- Instagram : collez le lien complet (https://www.instagram.com/votre_compte) dans Administration → Paramètres → Instagram.
