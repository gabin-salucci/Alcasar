# Alcasar — Portail Captif Personnalisé pour Réseau Scolaire

**Projet** : L'Oreille cassée (1937) — La Plateforme
**Auteur** : bjb

## Objectif du projet

Le but de ce projet est de créer un **portail captif personnalisé avec Alcasar**. Un portail captif est une page Web qui s'affiche aux utilisateurs lorsqu'ils se connectent au réseau de l'école, afin de contrôler et sécuriser l'accès à Internet.

## Sommaire

1. [Étude préliminaire](#1-étude-préliminaire)
2. [Architecture réseau](#2-architecture-réseau)
3. [Déploiement d'Alcasar](#3-déploiement-dalcasar)
4. [Configuration du portail captif par défaut](#4-configuration-du-portail-captif-par-défaut)
5. [Configuration des fonctionnalités](#5-configuration-des-fonctionnalités)
6. [Authentification externe (RADIUS)](#6-authentification-externe-radius)
7. [Surveillance du trafic et gestion des logs](#7-surveillance-du-trafic-et-gestion-des-logs)
8. [Gestion des utilisateurs](#8-gestion-des-utilisateurs)
9. [Tests et validation](#9-tests-et-validation)
10. [Formation du personnel](#10-formation-du-personnel)
11. [Scripts](#11-scripts)
12. [Guide de maintenance](#12-guide-de-maintenance)
13. [Base de connaissances](#13-base-de-connaissances)
14. [Compétences visées](#14-compétences-visées)

---

## 1. Étude préliminaire

### Contexte
Une école souhaite contrôler l'accès de ses élèves, enseignants et visiteurs à son réseau Wi-Fi/Ethernet. Aujourd'hui, n'importe quel appareil connecté peut accéder à Internet sans contrôle, sans traçabilité et sans filtrage.

### Besoins identifiés

| Besoin | Justification |
|---|---|
| Authentification nominative | Savoir qui est connecté à tout moment (obligation légale de conservation des logs de connexion) |
| Filtrage de contenu | Bloquer les sites inappropriés pour un public mineur (pornographie, violence, jeux d'argent) |
| Quotas de bande passante | Éviter qu'un utilisateur ne sature le réseau (streaming, téléchargements) |
| Limitation horaire | Restreindre l'accès aux heures de cours |
| Journalisation | Conserver les preuves de connexion en cas d'incident (cadre légal hébergeur) |
| Groupes différenciés | Élèves, enseignants et administrateurs n'ont pas les mêmes droits |

### Informations nécessaires et pourquoi

| Information collectée | Pourquoi |
|---|---|
| Identifiant + mot de passe | Authentifier l'utilisateur |
| Adresse MAC de l'appareil | Identifier la machine sur le réseau |
| Adresse IP attribuée | Tracer l'activité réseau |
| Horodatage de connexion/déconnexion | Conformité légale (durée de conservation 1 an) |
| Volume de données échangées | Statistiques et détection d'anomalies |
| Sites visités (logs DNS) | Sécurité et détection d'activité malveillante |

### Objectifs du portail captif

- Authentifier chaque utilisateur avant tout accès à Internet.
- Appliquer une politique de sécurité différenciée par profil (élève / enseignant / admin).
- Filtrer automatiquement les contenus inadaptés.
- Conserver des logs exploitables en cas d'incident.
- Être personnalisé visuellement à l'image de l'école.

---

## 2. Architecture réseau

```
                Internet
                    |
              [Box / Routeur]
                    |
              ens33 (WAN - NAT)
                    |
          +----------------------+
          |   VM Alcasar         |
          |   Mageia 9 + Alcasar |
          |   3.7.2              |
          +----------------------+
                    |
              ens34 (LAN) -- tun0
                    |
            192.168.182.1/24
                    |
        +-----------+-------------+
        |                         |
   Poste eleve              Poste enseignant
  192.168.182.x             192.168.182.x
  (DHCP via Chilli)         (DHCP via Chilli)
```

### Détails techniques

| Élément | Valeur |
|---|---|
| Interface WAN | `ens33` — NAT VMware (accès Internet) |
| Interface LAN | `ens34` → bridgée via `tun0` |
| Réseau LAN Alcasar | `192.168.182.0/24` |
| IP du portail | `192.168.182.1` |
| Plage DHCP clients | `192.168.182.2` – `192.168.182.254` |
| Nom d'organisme | `LaPlateformeEcole` |
| URL d'administration | `https://192.168.182.1/acc` ou `https://alcasar.lan/acc` |

---

## 3. Déploiement d'Alcasar

### Choix de l'environnement
Déploiement sur **machine virtuelle VMware Workstation**, à partir de l'ISO officielle tout-en-un :

```
Mageia-9-x86_64-Alcasar-3.7.2.iso
```

Cette ISO intègre directement Mageia 9 (BIOS legacy, sans interface graphique) et Alcasar 3.7.2, ce qui évite les étapes manuelles de téléchargement/compilation.

### Configuration de la VM

| Paramètre | Valeur |
|---|---|
| RAM | 2 Go |
| Disque | 40 Go |
| Processeurs | 2 |
| Carte réseau 1 | NAT (WAN) |
| Carte réseau 2 | Host-only (LAN) |
| Firmware | BIOS (EFI désactivé) |

### Étapes d'installation

1. Création de la VM, montage de l'ISO, boot en mode texte.
2. Installation guidée de Mageia 9 (partitionnement automatique, mot de passe root).
3. Installation automatique d'Alcasar à la fin du processus Mageia.
4. Configuration interactive d'Alcasar :
   - Interface WAN : `ens33`
   - Interface LAN : `ens34`
   - Nom de l'organisme : `LaPlateformeEcole`
   - Mot de passe administrateur du portail
5. Redémarrage. Au boot, le message suivant confirme le succès :

```
Bienvenue sur ALCASAR Version 3.7.2 (Mageia 9)
Connectez-vous à l'URL 'https://alcasar.lan/acc'
```

### Configuration réseau côté poste client (Windows)

Le PC administrateur est relié au LAN Alcasar via l'adaptateur **VMware Network Adapter VMnet1** (Host-only), configuré en IP statique :

| Paramètre | Valeur |
|---|---|
| Adresse IP | `192.168.182.2` |
| Masque | `255.255.255.0` |
| Passerelle | `192.168.182.1` |

---

## 4. Configuration du portail captif par défaut

Réalisée depuis l'interface d'administration (`https://192.168.182.1/acc`), menu **Réseau → Portail captif** et **Personnalisation** :

### Informations sur le réseau
- Nom de l'organisme : `LaPlateformeEcole`
- Adresse IP / plage DHCP du réseau pédagogique
- Durée de bail DHCP

### Règles d'utilisation
- Charte informatique affichée avant connexion (CGU, respect du matériel, interdiction de contournement du portail).
- Mention de la durée de conservation des logs de connexion (obligation légale : 1 an).

### Personnalisation visuelle
- Logo de l'établissement intégré sur la page de connexion.
- Titre personnalisé : « Bienvenue sur le réseau de La Plateforme ».
- Couleurs adaptées à la charte graphique de l'école.
- Message d'erreur personnalisé en cas d'échec d'authentification.

---

## 5. Configuration des fonctionnalités

### Authentification des utilisateurs
- Seuls les utilisateurs disposant d'un compte créé par l'administrateur peuvent accéder à Internet.
- Mise en place de **groupes** (élèves, enseignants, admins) avec des droits différenciés.

### Surveillance du trafic réseau
- Tableau de bord Alcasar : utilisateurs connectés, bande passante consommée, sessions actives.
- Détection des comportements anormaux (pics de bande passante, multiples échecs d'authentification).

### Gestion des logs
- Logs RADIUS (authentifications réussies/échouées).
- Logs de connexion/déconnexion (Chilli).
- Logs DNS (sites consultés, filtrage).
- Rotation automatique des logs (logrotate).

### Filtrage de contenu (DNS)
- Activation des listes noires UT1 (Université Toulouse 1) intégrées à Alcasar : contenu adulte, malware, phishing, jeux d'argent.
- Mise à jour régulière via `alcasar-bl.sh --update`.

---

## 6. Authentification externe (RADIUS)

Alcasar offre plusieurs options d'authentification (RADIUS, LDAP). Le choix retenu pour ce projet est **FreeRADIUS**, intégré nativement à Alcasar.

### Pourquoi RADIUS plutôt que LDAP
- Solution embarquée par défaut dans Alcasar (FreeRADIUS), pas de serveur tiers à déployer.
- Suffisant pour le cas d'usage école (pas d'annuaire Active Directory existant).
- Permet la gestion centralisée des comptes directement depuis l'interface Alcasar.

### Fonctionnement

```
Utilisateur -> Portail captif (Chilli) -> Requete Access-Request -> FreeRADIUS
                                                                        |
                                       Access-Accept / Access-Reject <-+
                                                |
                                  Chilli autorise ou bloque l'acces
```

### Mise en place

```bash
# Création d'un compte via l'utilitaire Alcasar
alcasar-user.sh --add --login "prenom.nom" --password "MotDePasse" --group "eleves"

# Test d'authentification RADIUS
radtest prenom.nom "MotDePasse" 127.0.0.1 0 testing123
```

Résultat attendu : `Access-Accept`.

---

## 7. Surveillance du trafic et gestion des logs

### Tableaux de bord (interface web)
- **Utilisateurs connectés** : login, IP, MAC, durée, volume de données.
- **Statistiques globales** : graphiques de bande passante par jour/semaine/mois.
- **Alertes** : tentatives de connexion échouées répétées.

### Fichiers de logs

| Fichier | Contenu |
|---|---|
| `/var/log/radiusd/radius.log` | Authentifications RADIUS (succès/échecs) |
| `journalctl -u chilli` | Connexions/déconnexions portail captif |
| `/var/log/syslog` | Logs système généraux |
| `/var/log/ulogd.syslogemu` | Trafic réseau filtré par le pare-feu |

### Commandes de consultation

```bash
# Sessions actives
radwho -nac

# Dernières authentifications échouées
grep 'Access-Reject' /var/log/radiusd/radius.log | tail -20

# Suivi en temps réel
tail -f /var/log/radiusd/radius.log
```

---

## 8. Gestion des utilisateurs

### Groupes définis

| Groupe | Bande passante | Durée session | Filtrage |
|---|---|---|---|
| Élèves | 5 Mbps | 6h/jour | Filtré (strict) |
| Enseignants | 20 Mbps | Illimitée | Partiel |
| Admins | Illimitée | Illimitée | Aucun |
| Visiteurs | 2 Mbps | 2h/jour | Très filtré |

### Opérations courantes

```bash
# Création d'un utilisateur
alcasar-user.sh --add --login "jean.dupont" --password "Pass123!" --group "eleves"

# Import en masse via CSV (login;password;groupe;nom;prenom;email)
# voir scripts/import_users.sh

# Suppression
alcasar-user.sh --del --login "jean.dupont"
```

---

## 9. Tests et validation

| # | Test | Résultat attendu | Statut |
|---|---|---|---|
| 1 | Accès interface admin `https://192.168.182.1/acc` | Page de login affichée | OK |
| 2 | Connexion compte admin | Dashboard Alcasar visible | OK |
| 3 | Service `chilli` actif | `systemctl status chilli` -> active (running) | OK |
| 4 | Attribution IP DHCP au poste client | IP en 192.168.182.x réservée | OK |
| 5 | Création de comptes utilisateurs | Comptes `admin.ecole` et `testuser` créés | OK |
| 6 | Test RADIUS (`radtest`) | `Access-Accept` reçu | OK |
| 7 | Affichage du portail captif depuis un poste client | Redirection automatique vers la page de connexion | OK|
| 8 | Authentification via le portail web | Accès Internet accordé après connexion | OK |
| 9 | Authentification avec identifiants invalides | Accès refusé | Ok |
| 10 | Vérification des logs après connexion | Entrée présente dans `radius.log` | Ok |
| 11 | Filtrage de contenu (site bloqué) | Page d'avertissement affichée | Ok |
| 12 | Dépassement de la durée max de session | Déconnexion automatique | OK |

> Les points 7 et 8 sont en cours de résolution (configuration du segment réseau Host-only entre le poste Windows et la VM Alcasar).

---

## 10. Formation du personnel

### Profils et besoins de formation

| Profil | Compétences à acquérir | Durée |
|---|---|---|
| Administrateur réseau | Installation, configuration complète, RADIUS, maintenance | 1 jour |
| Responsable informatique | Interface d'admin, gestion des comptes, consultation des logs | 3h |
| Enseignant / secrétariat | Déblocage utilisateur, réinitialisation mot de passe | 1h |
| Élève / utilisateur final | Connexion via le portail captif | 15 min |

### Procédure utilisateur (fiche à distribuer)

1. Connectez votre appareil au réseau Wi-Fi/Ethernet de l'école.
2. Ouvrez votre navigateur (Chrome, Firefox, Edge…).
3. La page de connexion Alcasar s'affiche automatiquement.
4. Entrez votre identifiant (`prenom.nom`) et votre mot de passe.
5. Cliquez sur **Se connecter** : vous avez accès à Internet.
6. Pour vous déconnecter : `http://alcasar.lan/logout/`

---

## 11. Scripts

Le dossier `scripts/` contient :

### `setup_users.sh`
Crée les comptes utilisateurs de base (admin + élève test), teste l'authentification RADIUS et met à jour les listes noires DNS.

```bash
bash scripts/setup_users.sh
```

### `import_users.sh`
Importe une liste d'utilisateurs depuis un fichier CSV (`login;password;groupe;nom;prenom;email`).

```bash
bash scripts/import_users.sh liste_eleves.csv
```

### `backup_alcasar.sh`
Sauvegarde la configuration complète d'Alcasar (RADIUS, Chilli, portail web) dans une archive datée.

```bash
bash scripts/backup_alcasar.sh
```

---

## 12. Guide de maintenance

### Mises à jour

```bash
# Mise à jour du système Mageia
urpmi --auto-update --auto

# Mise à jour des listes noires de filtrage DNS
alcasar-bl.sh --update
```

### Gestion des services

```bash
systemctl status alcasar radiusd chilli unbound

systemctl restart chilli       # portail captif
systemctl restart radiusd      # serveur RADIUS
systemctl restart unbound      # DNS / filtrage
```

### Sauvegarde et restauration

```bash
# Sauvegarde
tar czf alcasar_backup_$(date +%Y%m%d).tar.gz \
    /etc/raddb/ /etc/chilli/ /var/www/html/alcasar-web/

# Restauration
tar xzf alcasar_backup_YYYYMMDD.tar.gz -C /
systemctl restart alcasar
```

### Surveillance recommandée

- Vérifier quotidiennement les logs RADIUS (tentatives d'intrusion).
- Contrôler l'espace disque (`/var/log` < 80%).
- Mettre à jour les listes noires hebdomadairement.
- Effectuer une sauvegarde avant chaque mise à jour majeure.

### Contacts utiles

| Ressource | Lien |
|---|---|
| Documentation officielle | https://www.alcasar.net |
| Dépôt source | https://gitlab.adullact.net/alcasar/alcasar |
| Forum communautaire | https://www.alcasar.net/forum |

---

## 13. Base de connaissances

- [Mageia](https://www.mageia.org)
- [Alcasar](https://www.alcasar.net)
- [Alcasar — Téléchargement](https://www.alcasar.net/telecharger)
- [Serveur RADIUS (FreeRADIUS)](https://freeradius.org)
- [LDAP](https://fr.wikipedia.org/wiki/Lightweight_Directory_Access_Protocol)
- [Portail captif](https://fr.wikipedia.org/wiki/Portail_captif)

---

## 14. Compétences visées

- Administrer et sécuriser les infrastructures réseaux.
- Administrer et sécuriser les infrastructures systèmes.
- Participer à l'élaboration et à la mise en œuvre de la politique de sécurité.

---

## Rendu du projet

- [x] Étude préliminaire
- [x] Présentation du portail captif / Démonstration
- [x] Présentation des données retenues et traitées
- [x] Présentation des tests
- [x] Guide d'utilisation d'Alcasar
- [x] Présentation des scripts
- [x] Guide de maintenance (supplémentaire)
