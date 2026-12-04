# 🐳 POPEYE — Installer et utiliser l’application de vote

POPEYE est une application de vote réalisée pour le module **Epitech T-DOP-501**.
Ce guide explique comment la lancer sur votre ordinateur, depuis le téléchargement
du projet jusqu’au premier vote. Choisissez le démarrage rapide avec le
script, ou le guide manuel détaillé ; ne cumulez pas les deux préparations.

| Service | Technologie | Rôle |
|---|---|---|
| Poll | Python / Flask / Gunicorn | Affiche le formulaire de vote |
| Redis | Redis | Garde les messages en attente de traitement |
| Worker | Java | Traite les messages et écrit les votes |
| PostgreSQL | PostgreSQL | Enregistre durablement les votes |
| Result | Node.js | Lit et affiche les résultats |

```text
Utilisateur → Poll → Redis → Worker → PostgreSQL → Result → Affichage
```

## Démarrage rapide

**Prérequis déjà installés :** Bash, Git, OpenSSL, Docker Engine (ou Docker
Desktop avec moteur Linux) et Docker Compose. Le moteur Docker doit être
actif et accessible avec votre compte ; une connexion Internet est nécessaire.
Si un de ces points manque, commencez par [préparer l’ordinateur](#1-préparer-son-ordinateur).

Depuis le dossier où vous souhaitez télécharger le projet, dans un terminal
Bash Linux, macOS ou WSL, exécutez ces **quatre commandes** :

```bash
git clone --branch main https://github.com/EpitechMscProPromo2029/T-DOP-501-REN-5-1-popeye-5.git
cd T-DOP-501-REN-5-1-popeye-5
bash setup.sh
docker compose up -d --no-build --wait --wait-timeout 120
```

Attendez la réussite du setup avant la dernière commande. **Le script prépare
la configuration et construit les images ; il ne démarre pas les conteneurs.**
La dernière commande les crée/démarre et attend leur état de santé.
Ce parcours a été exécuté avec succès manuellement le **4 décembre 2026**,
après la PR #9, depuis un nouveau clone de **main au commit `5e3853f`**.
Le test utilisait `COMPOSE_PROJECT_NAME=popeye-evaluation`, sur la machine
de développement avec images de base déjà locales ; ce n’est pas un test
sur un deuxième ordinateur. Voir le [bilan de validation](#validation-technique-du-parcours-automatisé).

Ouvrez ensuite les deux interfaces sur la machine qui exécute Docker :

- **Poll : [http://localhost:8081](http://localhost:8081)**
- **Result : [http://localhost:8082](http://localhost:8082)**

Pour vérifier les cinq services puis, lorsque vous avez terminé, arrêter
et retirer les conteneurs/réseaux en conservant les volumes :

```bash
docker compose ps
docker compose down
```

Ces deux dernières commandes correspondent à des moments différents :
vérifiez/votez d’abord, n’utilisez down que pour terminer votre session.
Ne rajoutez pas `-v` pour un arrêt normal.

## Ce que prépare setup.sh

Le script se place dans son propre dossier et suit ce parcours :

1. Vérifie la présence de Git, Docker et OpenSSL, la disponibilité de Compose
   puis la réponse du moteur avec `docker info`. Bash est nécessaire pour
   l’exécuter ; Internet est requis pour les téléchargements, sans test
   spécifique de connexion Internet préalable dans le script.
2. Vérifie que le Compose, le modèle .env.example, les trois Dockerfiles et
   les deux fichiers d’initialisation PostgreSQL existent et sont lisibles.
3. Vérifie que Git ignore `.env` ; refuse un lien symbolique pour ce fichier.
4. Si `.env` existe, conserve son contenu et ses identifiants, exige un fichier
   ordinaire lisible et applique les permissions **600**.
5. Si `.env` manque, recherche les volumes Redis/PostgreSQL du projet choisi
   (`COMPOSE_PROJECT_NAME`, ou `popeye` par défaut). Un volume retrouvé bloque
   la génération : il faut restaurer le `.env` d’origine, pas créer d’autres
   mots de passe pour des données historiques.
6. Pour une nouvelle configuration, contrôle les noms de comptes du modèle,
   génère **quatre secrets indépendants de 256 bits** avec OpenSSL (64 caractères
   hexadécimaux chacun), conserve les options et remplace les marqueurs
   DB/USER par `popeye`. `umask 077`, `noclobber` et `chmod 600` protègent
   l’écriture ; aucun mot de passe n’est affiché par le script.
7. Valide la configuration sans l’afficher avec `docker compose config --quiet`,
   puis construit **successivement Poll, Worker et Result avec `--no-cache`**.
   Si une étape échoue, corrigez l’erreur avant de démarrer l’application.

Relancer le script ne remplace pas un `.env` existant, mais **reconstruit
les trois images sans cache**. La validation Compose n’est pas un test de
connexion SQL et la présence de .env ne garantit pas sa cohérence avec un
volume plus ancien. Ne régénérez pas des secrets pour contourner un refus.
Les limites de détection des volumes et de sélection du projet sont détaillées
dans la [documentation du setup](DOCUMENTATION_TECHNIQUE.md#273-lecture-du-script-étape-par-étape).

Le [guide manuel](#installation-manuelle--alternative-au-setup) ci-dessous
reste disponible comme **alternative**, sans obligation de le refaire après
un setup réussi. Après le démarrage rapide, passez directement au [premier vote](#11-voter)
ou aux [vérifications facultatives](#12-vérifications-techniques-facultatives).

## Validation technique du parcours automatisé

Tests manuels du **4 décembre 2026**, sur `main`, commit **`5e3853f`** après
la PR #9 : Ubuntu 24.04.2 LTS, HP ProBook 440 G6, 8 Go de RAM,
Docker 29.8.2 et Compose 5.5.1.

- Nouveau clone GitHub et quatre commandes du README exécutés avec succès.
- Quatre secrets générés automatiquement ; .env en mode 600 et ignoré par Git ;
  configuration Compose acceptée.
- Builds séquentiels sans cache : Poll **13,6 s**, Worker **58 s**, Result **8,6 s**.
- Trois réseaux et deux volumes neufs ; cinq services healthy en **environ 13 s**,
  endpoints `/readyz` opérationnels et affichage observé de **25 % par option**.
- `docker compose down` a retiré cinq conteneurs et trois réseaux, en gardant
  les deux volumes ; redémarrage réussi en **environ 12 s**.
- Deuxième setup réussi : contenu du .env **strictement conservé**, confirmé
  par comparaison SHA-256 ; deuxième build : Poll **12,3 s**, Worker **54 s**,
  Result **8,3 s**, soit **74,6 s** au total, puis cinq services
  healthy après application des nouvelles images.

Le projet `popeye-evaluation` a été sélectionné avec **COMPOSE_PROJECT_NAME**
pour isoler les volumes historiques. Les images de base étaient déjà locales
et le test a eu lieu sur la machine de développement, pas sur un autre
ordinateur. La conservation des volumes est confirmée, mais **la persistance
effective des votes n’est pas affirmée sans comparaison explicite avant/après**.
L’affichage 25 % est une observation d’interface, pas une preuve suffisante
à lui seul des comptes SQL. Ces essais ne sont pas un audit de sécurité exhaustif
ni une garantie de durée sur toutes les machines.

Docker exécute chaque service dans un **conteneur**, un environnement préparé
pour cette application. **Docker Compose** lit `compose.yaml` et lance les
cinq services ensemble. Vous n’avez pas à installer Python, Java, Node.js,
Redis ou PostgreSQL sur votre ordinateur.

**Branche d’évaluation : `main`.** Référence validée pour le parcours
automatisé : commit `5e3853f`, après le merge de la PR #9. Les résultats
consignés ici sont ceux des tests manuels communiqués ; leur consignation
documentaire ne les réexécute pas.

## Sommaire

- [Démarrage rapide](#démarrage-rapide)
- [Ce que prépare setup.sh](#ce-que-prépare-setupsh)
- [Validation technique du parcours automatisé](#validation-technique-du-parcours-automatisé)
- [Installation manuelle — alternative au setup](#installation-manuelle--alternative-au-setup)

1. [Préparer son ordinateur](#1-préparer-son-ordinateur)
2. [Vérifier les outils](#2-vérifier-les-outils)
3. [Télécharger le projet](#3-télécharger-le-projet)
4. [Repérer les fichiers](#4-repérer-les-fichiers)
5. [Créer la configuration locale](#5-créer-la-configuration-locale)
6. [Vérifier la configuration](#6-vérifier-la-configuration)
7. [Construire les images sans cache](#7-construire-les-images-sans-cache)
8. [Démarrer les cinq services](#8-démarrer-les-cinq-services)
9. [Vérifier leur état](#9-vérifier-leur-état)
10. [Ouvrir les interfaces](#10-ouvrir-les-interfaces)
11. [Voter](#11-voter)
12. [Vérifications techniques facultatives](#12-vérifications-techniques-facultatives)
13. [Arrêter et reprendre sans perdre les votes](#13-arrêter-et-reprendre-sans-perdre-les-votes)
14. [Résoudre les problèmes courants](#14-résoudre-les-problèmes-courants)
15. [Choix techniques et documentation](#15-choix-techniques-et-documentation)

## Installation manuelle — alternative au setup

Ce parcours conserve toutes les étapes pédagogiques de préparation. Il est
**une alternative à `bash setup.sh`**, pas un complément obligatoire.
Si le setup a réussi, n’exécutez pas à nouveau la création de .env et les
builds des étapes 5–7 : passez aux [états des services](#9-vérifier-leur-état),
aux [interfaces](#10-ouvrir-les-interfaces) et au [vote](#11-voter).
Les étapes d’exploitation et de dépannage servent aux deux parcours.

## 1. Préparer son ordinateur

Il vous faut un ordinateur compatible avec Docker, une connexion Internet,
un navigateur et un **terminal**. Le terminal est une fenêtre dans laquelle
on saisit les commandes. Vous aurez aussi besoin de **Git**, **OpenSSL** et
de Docker avec le plugin **Docker Compose**.

Les blocs `bash` de ce guide s’exécutent sous Linux, macOS ou dans une
distribution Linux **WSL** sous Windows, **pas directement dans PowerShell
ou CMD**. Ne tapez pas les lignes qui délimitent les blocs ; copiez seulement les commandes.

### Ubuntu / Debian — environnement de référence

Sur Ubuntu, ouvrez Terminal depuis le menu ou avec `Ctrl` + `Alt` + `T`.
Sur Debian, ouvrez l’application de terminal de votre bureau. Dans ce terminal :

```bash
sudo apt-get update
sudo apt-get install -y git openssl ca-certificates curl
```

La première commande actualise la liste des paquets ; la seconde installe
Git, OpenSSL, les certificats et curl pour les contrôles HTTP facultatifs.
`sudo` demande votre mot de passe système, qui n’est normalement pas affiché.
Attendez la fin sans erreur. Si l’accès réseau échoue, rétablissez Internet
avant de recommencer ; si sudo est refusé, demandez à l’administrateur.

Installez ensuite Docker Engine **en suivant la page correspondant à votre système** :

- [Installation officielle Ubuntu](https://docs.docker.com/engine/install/ubuntu/).
- [Installation officielle Debian](https://docs.docker.com/engine/install/debian/).
- [Installation de Docker Compose](https://docs.docker.com/compose/install/).

Suivez la méthode du dépôt de paquets officiel et installez aussi le plugin
Compose. N’exécutez pas un script distant d’installation sans le lire.
Ne suivez pas simultanément plusieurs méthodes d’installation Docker.

### Windows — Docker Desktop et WSL 2

Suivez l’[installation officielle Docker Desktop pour Windows](https://docs.docker.com/desktop/setup/install/windows-install/)
et ses prérequis WSL 2/virtualisation. Utilisez des **conteneurs Linux**,
activez l’intégration WSL pour votre distribution dans Docker Desktop,
puis ouvrez « Ubuntu » ou votre distribution WSL depuis le menu Démarrer.
Installez Git et OpenSSL dans cette distribution avec les commandes Linux
ci-dessus si elle utilise Ubuntu/Debian. Gardez Docker Desktop ouvert et
attendez qu’il soit opérationnel. Effectuez la suite depuis ce terminal WSL.

### macOS — Docker Desktop

Suivez l’[installation officielle Docker Desktop pour Mac](https://docs.docker.com/desktop/setup/install/mac-install/),
choisissez la version adaptée à votre processeur, lancez Docker Desktop
et attendez qu’il soit opérationnel. Ouvrez Terminal depuis Applications
→ Utilitaires, puis lancez `bash` pour suivre les blocs Bash ci-dessous.
Vérifiez Git et OpenSSL à l’étape 2 ; si Git est absent, `git --version`
peut proposer les outils de ligne de commande Apple. Si OpenSSL est absent,
installez-le avec votre gestionnaire de paquets habituel ou l’aide de votre
administrateur. Docker Desktop comprend Compose.

**Compatibilité :** Ubuntu 24.04 sur x86_64 est l’environnement testé.
Les parcours Windows/macOS sont des instructions d’installation, pas des
validations du projet effectuées sur ces systèmes. Utilisez une version
actuelle de Compose acceptant les options de ce guide ; les versions testées
(Docker 29.8.2, Compose 5.5.1) ne sont pas des minima démontrés.

## 2. Vérifier les outils

Dans votre terminal, depuis n’importe quel dossier :

```bash
git --version
docker --version
docker compose version
openssl version
```

Chaque commande doit afficher une version, sans « command not found ».
Cela confirme la présence du programme. Une erreur sur `docker compose`
indique notamment que le plugin manque ou n’est pas accessible.

Vérifiez ensuite que le moteur Docker répond réellement :

```bash
docker info
```

Une sortie avec les informations du serveur, sans erreur de connexion,
confirme que Docker fonctionne. **Docker installé n’est pas forcément démarré.**
Avec Docker Desktop, ouvrez l’application et attendez son état opérationnel.
Sur Linux avec Docker Engine et systemd :

```bash
sudo systemctl status docker
```

L’état attendu est `active (running)` ; appuyez sur `q` si l’affichage reste
ouvert. Si le service est arrêté, lancez :

```bash
sudo systemctl start docker
docker info
```

Une erreur `permission denied` sur le socket Docker signifie que votre
compte n’a pas les droits nécessaires. Faites appliquer la
[procédure officielle de post-installation Linux](https://docs.docker.com/engine/install/linux-postinstall/)
par une personne autorisée, puis rouvrez la session si le groupe a été modifié.
Le groupe `docker` donne des privilèges importants, comparables à root.
**N’utilisez pas `chmod 777` sur le socket.** La suite suppose que votre compte
peut exécuter `docker info` sans sudo ; réglez ce point avant de continuer.

## 3. Télécharger le projet

Choisissez le dossier dans lequel vous voulez ranger le projet. Puis :

```bash
git clone --branch main https://github.com/EpitechMscProPromo2029/T-DOP-501-REN-5-1-popeye-5.git
cd T-DOP-501-REN-5-1-popeye-5
```

Un **dépôt Git** regroupe les fichiers du projet et leur historique.
`git clone` en télécharge une copie ; `--branch main` sélectionne la branche
évaluée. `cd` entre dans le dossier créé. Si le dépôt est privé, il faut
l’autorisation GitHub et votre authentification habituelle ; ne placez aucun
token ni mot de passe dans ce guide ou dans l’URL. Si le dossier existe déjà,
ne l’écrasez pas : vérifiez cette copie ou clonez depuis un autre dossier.

Contrôlez ensuite votre emplacement et la branche :

```bash
pwd
ls -la
git branch --show-current
```

`pwd` doit se terminer par le nom du dépôt, `ls -la` doit montrer notamment
`compose.yaml` et `.env.example`, et la dernière commande doit répondre :

```text
main
```

**Toutes les commandes suivantes s’exécutent dans ce dossier**, sauf indication
contraire. Une erreur « no configuration file provided » vient souvent d’un
terminal ouvert ailleurs : revenez dans le dossier avant de relancer Compose.

## 4. Repérer les fichiers

| Chemin | Utilité |
|---|---|
| `README.md` | Ce guide pratique |
| `DOCUMENTATION_TECHNIQUE.md` | Explications, expériences, diagnostics, limites et soutenance |
| `compose.yaml` | Décrit les cinq services, réseaux, volumes et sondes |
| `setup.sh` | Vérifie les prérequis, prépare .env puis construit les trois images sans cache ; ne lance pas les services |
| `.env.example` | Modèle public sans mots de passe réels |
| `.gitignore` | Exclut notamment la configuration locale de Git |
| `poll/Dockerfile` | Recette de construction de Poll |
| `worker/Dockerfile` | Recette de compilation et d’exécution Java |
| `result/Dockerfile` | Recette de construction de Result |
| `database/schema.sql` | Création de la table votes sur base neuve |
| `database/init-roles.sh` | Création des comptes et droits applicatifs sur base neuve |

Vous n’avez à créer manuellement ni table SQL, ni utilisateur SQL, ni réseau,
ni volume. Compose et l’initialisation PostgreSQL s’en chargent.

## 5. Créer la configuration locale

Une variable de configuration est un nom associé à une valeur, par exemple
le nom de la base. Les mots de passe restent dans **`.env`**, un fichier local
ignoré par Git, séparé du code. Compose y lit les valeurs nécessaires à ses
services. Ce fichier n’est pas un coffre-fort : gardez-le privé et ne le publiez pas.

Vous pouvez examiner **le modèle public uniquement** :

```bash
less .env.example
```

Appuyez sur `q` pour quitter. Ne remplacez pas cette commande par l’affichage
de votre `.env` réel. Le modèle prévoit quatre mots de passe différents et
les comptes fixes `popeye_worker` et `popeye_result`, exigés par le script SQL.

**Avant toute création manuelle de nouveaux secrets :** si .env manque
mais que le projet a déjà servi, recherchez ses volumes Redis/PostgreSQL.
Leur présence impose de retrouver le .env d’origine, pas de générer d’autres
mots de passe. Le setup effectue un garde-fou automatique pour les noms du
projet sélectionné ; les deux options manuelles ci-dessous ne le font pas.
Utilisez-les uniquement pour une première installation sans données
historiques, ou après vérification explicite de l’absence de ces volumes.
Un autre nom de projet produit d’autres volumes, sans changer les mots de
passe du .env local existant. Voir [volumes et isolation](DOCUMENTATION_TECHNIQUE.md#272-volumes-nommés-par-le-projet-compose).

### Bloc de création de .env — parcours manuel uniquement

Ce bloc reprend le modèle, préserve ses options et commentaires, remplace
les deux marqueurs `CHANGE_ME` par `popeye` et génère quatre mots de passe
sans les afficher. `openssl rand -hex 32` produit, pour chaque secret,
32 octets aléatoires représentés par 64 caractères hexadécimaux.

**N’exécutez pas d’abord `cp .env.example .env`.** Le bloc suivant crée lui-même
`.env` et refuse une configuration existante, y compris un lien symbolique.
Ne l’exécutez qu’une fois, à la racine du projet :

```bash
(
    set +x
    set +v
    set -eu
    umask 077

    if [ -e .env ] || [ -L .env ]; then
        printf '%s\n' 'Refus : .env existe déjà. Conservez-le, aucun secret remplacé.' >&2
        exit 1
    fi
    test -r .env.example
    grep -qx 'POSTGRES_WORKER_USER=popeye_worker' .env.example
    grep -qx 'POSTGRES_RESULT_USER=popeye_result' .env.example
    for key in REDIS_PASSWORD POSTGRES_DB POSTGRES_USER POSTGRES_PASSWORD \
               POSTGRES_WORKER_PASSWORD POSTGRES_RESULT_PASSWORD; do
        count=$(grep -c "^${key}=" .env.example || true)
        if [ "$count" -ne 1 ]; then
            printf 'Modèle inattendu : vérifier la variable %s.\n' "$key" >&2
            exit 1
        fi
    done

    redis_password=$(openssl rand -hex 32)
    admin_password=$(openssl rand -hex 32)
    worker_password=$(openssl rand -hex 32)
    result_password=$(openssl rand -hex 32)

    set -o noclobber
    exec 3> .env
    trap 'rm -f -- .env' EXIT
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            REDIS_PASSWORD=*) printf 'REDIS_PASSWORD=%s\n' "$redis_password" ;;
            POSTGRES_PASSWORD=*) printf 'POSTGRES_PASSWORD=%s\n' "$admin_password" ;;
            POSTGRES_WORKER_PASSWORD=*) printf 'POSTGRES_WORKER_PASSWORD=%s\n' "$worker_password" ;;
            POSTGRES_RESULT_PASSWORD=*) printf 'POSTGRES_RESULT_PASSWORD=%s\n' "$result_password" ;;
            POSTGRES_DB=CHANGE_ME|POSTGRES_DB=) printf 'POSTGRES_DB=popeye\n' ;;
            POSTGRES_USER=CHANGE_ME|POSTGRES_USER=) printf 'POSTGRES_USER=popeye\n' ;;
            *) printf '%s\n' "$line" ;;
        esac
    done < .env.example >&3
    exec 3>&-
    chmod 600 .env
    trap - EXIT
    printf '%s\n' '.env créé : quatre secrets distincts générés, contenu non affiché.'
)
```

Le résultat attendu est le message de création, sans les secrets.
`umask 077` et `chmod 600` réservent l’accès ordinaire au propriétaire sur
les systèmes de fichiers Unix. Sous WSL, travaillez de préférence dans le
système de fichiers Linux pour ces permissions. En cas de modèle inattendu
ou d’échec OpenSSL, arrêtez-vous et corrigez l’erreur avant de poursuivre.
Ne lancez pas ensuite une seconde méthode de génération.

### Saisie dans un éditeur — autre option du parcours manuel

Seulement si vous n’avez pas utilisé la méthode automatique, voici le
principe de la copie du modèle avec protection contre l’écrasement :

```bash
if [ -e .env ] || [ -L .env ]; then
    printf '%s\n' 'Refus : .env existe déjà.' >&2
else
    (umask 077; cp .env.example .env && chmod 600 .env)
fi
```

Ouvrez alors `.env` dans votre éditeur de texte local. Remplacez
POSTGRES_DB et POSTGRES_USER par `popeye`, conservez `popeye_worker` et
`popeye_result`, et remplissez les quatre champs PASSWORD avec **quatre**
valeurs issues de `openssl rand -hex 32`, générées séparément dans votre
terminal privé. Ne copiez aucune valeur de mot de passe dans Git ou dans
une capture. Conservez REDIS_HOST, POSTGRES_HOST, POSTGRES_PORT et les quatre
options du modèle. Enregistrez avant l’étape suivante.
Le bloc de création précédent évite cette saisie et l’affichage local des
secrets. Avec le parcours rapide, setup.sh prend déjà en charge cette étape.

**Si `.env` existait déjà :** ne le remplacez pas. Si vous avez aussi des
volumes de base existants, leurs mots de passe enregistrés doivent rester
cohérents avec ce fichier. Modifier `.env` après la première initialisation
ne change pas automatiquement les comptes PostgreSQL déjà stockés.

## 6. Vérifier la configuration

À la racine du dépôt :

```bash
docker compose config --quiet
git check-ignore .env
```

La première commande lit et valide la configuration sans démarrer les
services. Elle doit terminer sans erreur ni message. Elle ne prouve pas
encore la disponibilité du moteur ou de l’application. La seconde doit
afficher `.env`, confirmant qu’il est ignoré par Git. Une erreur « variable
required » signifie que le fichier local est absent ou incomplet.

**N’affichez pas `docker compose config` sans `--quiet`** pour demander de
l’aide : la configuration résolue peut contenir vos secrets. N’affichez pas `.env`.

## 7. Construire les images sans cache

Une **image** est le modèle à partir duquel Docker crée un conteneur.
Un **Dockerfile** en est la recette. Le cache réutilise d’habitude les étapes
inchangées ; la démonstration du sujet demande de reconstruire sans ce cache.

Choisissez **une seule** des deux méthodes suivantes, dans le dossier du projet.

**Méthode standard :**

```bash
docker compose build --no-cache
```

**Alternative séquentielle pour limiter les constructions simultanées :**

```bash
docker compose build --no-cache poll
docker compose build --no-cache worker
docker compose build --no-cache result
```

Chaque construction doit se terminer sans erreur. Les sorties d’installation
et de compilation sont normales ; leur durée dépend de votre ordinateur,
d’Internet et des registres/dépendances disponibles. La méthode séquentielle
ne réduit pas forcément le besoin mémoire du build Java lui-même, mais évite
de lancer les trois builds en parallèle.

`--no-cache` réexécute les étapes applicatives ; il ne force pas nécessairement
le téléchargement de bases plus récentes. `--pull` est une option distincte
pour actualiser ces bases, **pas une obligation supplémentaire du sujet**.
Redis et PostgreSQL utilisent des images officielles : aucun Dockerfile
applicatif supplémentaire n’est nécessaire ; leur image est récupérée si
elle manque au démarrage.

Vérifiez les images disponibles :

```bash
docker compose images
docker image ls
```

Compose peut ne rien lister avant la création des conteneurs. `docker image ls`
permet alors de retrouver `popeye-poll`, `popeye-worker` et `popeye-result`,
tag `1.0`. Ne cherchez pas à obtenir les mêmes identifiants que ceux des
constructions historiques. En cas d’échec, lisez la première erreur du build,
vérifiez Internet puis relancez seulement le service concerné.

## 8. Démarrer les cinq services

Une fois les images construites, toujours dans le dépôt :

```bash
docker compose up -d --no-build --wait --wait-timeout 120
```

| Argument | Effet |
|---|---|
| `up` | Crée ce qui manque et démarre les services |
| `-d` | Laisse tourner les conteneurs en arrière-plan |
| `--no-build` | Réutilise les images construites à l’étape 7 |
| `--wait` | Attend l’état attendu des services ; les cinq possèdent une sonde |
| `--wait-timeout 120` | Limite cette attente à 120 secondes |

Sur une première installation, Compose crée trois réseaux et deux volumes.
Redis démarre ; PostgreSQL initialise son cluster vierge, crée la base,
la table votes puis les comptes et leurs privilèges. Poll attend Redis sain,
Worker attend Redis/PostgreSQL sains, Result attend PostgreSQL sain.
Les healthchecks vérifient ensuite les services. Certaines étapes s’exécutent
en parallèle ; vous n’avez aucune commande SQL ni création de volume à ajouter.

**Les scripts PostgreSQL ne sont joués que lors de l’initialisation sur
stockage vierge.** Un volume existant est réutilisé sans recréer ses comptes.
Si l’attente expire, les conteneurs peuvent encore être démarrés : consultez
l’état et les journaux ci-dessous avant toute action, sans effacer les volumes.

## 9. Vérifier leur état

```bash
docker compose ps
```

Lisez les colonnes SERVICE et STATUS. Vous devez retrouver **cinq services**
avec une santé `healthy`. Exemple **illustratif**, pas une sortie de votre machine :

```text
poll       healthy
redis      healthy
worker     healthy
postgres   healthy
result     healthy
```

`running` signifie que le processus tourne ; `starting`, que la santé est en
cours d’établissement ; `healthy`, que la sonde réussit ; `unhealthy`, que
les échecs requis ont été atteints ; `exited`, que le processus s’est terminé.
Pour voir aussi les services arrêtés : `docker compose ps -a`.
Un état sain ne remplace pas le test du vote. En cas de service unhealthy/exited,
consultez l’étape 14 avant de continuer.

## 10. Ouvrir les interfaces

Copiez chaque adresse complète dans la barre d’adresse de votre navigateur :

- **Voter : [http://127.0.0.1:8081](http://127.0.0.1:8081)**
- **Voir les résultats : [http://127.0.0.1:8082](http://127.0.0.1:8082)**

Les pages sont publiées sur **l’ordinateur qui exécute Docker**. Redis,
PostgreSQL et Worker n’exposent pas de port sur l’hôte. Si Docker fonctionne
sur un serveur distant, votre propre localhost n’est pas celui du serveur :
utilisez un accès autorisé adapté, par exemple un tunnel SSH vers les deux
ports ou un navigateur sur le serveur. Il n’est pas nécessaire de modifier
la configuration réseau du projet pour un test local.

## 11. Voter

1. Gardez Poll dans un onglet et Result dans un deuxième.
2. Choisissez une option dans Poll, puis utilisez le bouton de vote.
3. Regardez Result et attendez quelques secondes si nécessaire.
4. Changez votre choix dans Poll, puis observez la modification.

Poll envoie un message à Redis ; Worker l’enregistre dans PostgreSQL ;
Result lit les comptes et les transmet à la page. Le navigateur conserve
un identifiant de votant dans un **cookie**. Le même navigateur peut donc
modifier sa ligne existante au lieu de créer un votant supplémentaire.
Pour simuler plusieurs personnes, utilisez des profils ou sessions réellement
distincts ; plusieurs fenêtres privées du même navigateur peuvent partager
une session. Ne publiez pas les identifiants contenus dans les cookies ou logs.

Sur stockage vierge, aucun vote n’est préchargé. L’interface Result affiche
par défaut 25 % par option quand il n’y a aucun vote ; fiez-vous aussi au
total. Un défaut d’arrondi connu peut attribuer un résidu à la dernière
option : les comptes SQL sont la référence, voir la documentation détaillée.

## 12. Vérifications techniques facultatives

Ces commandes s’exécutent dans le dépôt. curl doit être installé **sur
l’hôte** pour les contrôles suivants ; il n’est pas requis dans l’image Result.

### HTTP

```bash
curl -I http://127.0.0.1:8081
curl -I http://127.0.0.1:8082
curl -i http://127.0.0.1:8081/healthz
curl -i http://127.0.0.1:8081/readyz
curl -i http://127.0.0.1:8082/healthz
curl -i http://127.0.0.1:8082/readyz
```

`-I` demande seulement les en-têtes par HEAD ; `-i` affiche en-têtes et
réponse à une requête GET. Le résultat attendu est HTTP 200. healthz indique
que le serveur répond ; readyz vérifie aussi sa dépendance. Si curl ne peut
pas se connecter, vérifiez l’adresse, Docker et l’état des conteneurs.

### File Redis et résultat SQL

```bash
docker compose exec -T redis redis-cli LLEN votes
```

`exec -T` lance une commande dans le conteneur sans terminal interactif.
Le client Redis utilise l’authentification déjà configurée. La longueur de
file doit normalement revenir à zéro après traitement. **Zéro ne prouve
pas à lui seul l’écriture SQL** : vérifiez également les comptes :

```bash
docker compose exec -T postgres sh -c '
    PGPASSWORD="$POSTGRES_RESULT_PASSWORD" \
    psql \
        -h 127.0.0.1 \
        -U "$POSTGRES_RESULT_USER" \
        -d "$POSTGRES_DB" \
        -w \
        -v ON_ERROR_STOP=1 \
        -c "SELECT current_user;" \
        -c "SELECT vote, COUNT(*) FROM votes GROUP BY vote ORDER BY vote;" \
        -c "SELECT COUNT(*) AS total_votes FROM votes;"
'
```

Cette commande lit les résultats avec le compte **popeye_result**, sans
modifier de donnée ni afficher le mot de passe. Le total attendu dépend
des sessions qui ont voté ; aucune ligne de groupe n’est affichée pour une
option à zéro. Un refus d’authentification demande de vérifier la cohérence
de la configuration et de la base existante, pas de supprimer les données.

### Journaux

```bash
docker compose logs --tail 50
```

Repérez le nom du service et les erreurs récentes. Pour cibler un service :

```bash
docker compose logs --tail 50 poll
docker compose logs --tail 50 worker
docker compose logs --tail 50 result
docker compose logs --tail 50 postgres
docker compose logs --tail 50 redis
```

Les logs aident à distinguer un problème de démarrage, connexion ou traitement.
Ils peuvent contenir des identifiants de votants et des détails sensibles :
masquez-les avant de partager une capture. N’affichez pas l’environnement complet.

## 13. Arrêter et reprendre sans perdre les votes

Toujours dans le dépôt, choisissez l’action adaptée ; ne lancez pas tous
les blocs successivement pour un arrêt normal.

**Arrêter sans supprimer les conteneurs :**

```bash
docker compose stop
```

**Relancer ces conteneurs existants :**

```bash
docker compose start
```

Puis, pour attendre explicitement leur disponibilité :

```bash
docker compose up -d --no-build --wait --wait-timeout 120
docker compose ps
```

**Retirer les conteneurs et réseaux du projet, en conservant les volumes :**

```bash
docker compose down
```

Un conteneur arrêté existe encore et peut repartir avec start. Un conteneur
retiré sera recréé par up. Les votes persistants restent dans le volume
PostgreSQL, la file Redis dans son volume ; conservez aussi le `.env` cohérent.
Un volume n’est cependant pas une sauvegarde indépendante du disque.
Les volumes sont préfixés par le nom du projet Compose : `popeye_redis_data`
et `popeye_postgres_data` par défaut, `popeye-evaluation_redis_data` et
`popeye-evaluation_postgres_data` pour le projet `popeye-evaluation`.
Deux clones utilisant tous deux le projet `popeye` ne sont pas isolés par
leur seul emplacement. Des projets distincts isolent ces volumes et les
réseaux, mais les ports 8081/8082 et tags d’images `popeye-*:1.0` restent
partagés sur le même moteur Docker : une coexistence demande aussi des
ports distincts et une gestion explicite des tags.

### Réinitialisation complète et destructive

**Facultatif, inutile à la première installation. La commande suivante
supprime les volumes concernés et les votes enregistrés.** Ne l’utilisez
que si vous voulez délibérément effacer ce projet, après sauvegarde et
vérification de ses ressources. Ce n’est jamais une solution générique
à un problème de connexion :

```bash
docker compose down -v
```

## 14. Résoudre les problèmes courants

| Problème | Cause possible | Action à effectuer |
|---|---|---|
| Docker command not found | Docker absent ou terminal non configuré | Installer Docker officiellement, puis rouvrir le terminal |
| Docker daemon unavailable | Moteur arrêté | Ouvrir Docker Desktop ou démarrer le service Linux ; refaire docker info |
| Permission denied sur Docker | Compte sans accès autorisé | Vérifier les droits avec l’administrateur ; jamais chmod 777 |
| Repository not found | Dépôt privé ou authentification absente | Vérifier l’accès GitHub et l’URL, sans exposer de token |
| Le setup refuse un volume existant sans .env | Données persistantes du même projet retrouvées | Restaurer le .env d’origine ; ne pas effacer le volume pour contourner ce refus |
| Variable required | .env absent, incomplet ou mauvais dossier | Vérifier le fichier local dans l’éditeur et config --quiet ; ne pas le publier |
| Port already allocated | 8081/8082 déjà utilisé, notamment par un ancien LAB | Identifier l’occupant (ss -ltnp sous Linux, lsof -nP -iTCP:8081 -sTCP:LISTEN sur macOS), arrêter uniquement le service connu si autorisé |
| Build failed | Internet, registre ou dépendance indisponible | Lire la première erreur, vérifier Internet, relancer le build du service concerné |
| Service unhealthy | Dépendance ou service non prêt | docker compose ps -a puis logs du service et de sa dépendance ; corriger avant de relancer |
| PostgreSQL authentication failed | .env incompatible avec les comptes d’un volume existant | Retrouver la configuration correcte ou effectuer une rotation SQL contrôlée ; conserver les données |
| Aucun résultat visible | Vote non traité, connexion ou ressource navigateur manquante | Vérifier file Redis, Worker, SQL et logs Result ; le frontend charge aussi AngularJS depuis Internet |
| command not found / no configuration file dans un nouveau terminal | Mauvais dossier ou fonction locale non disponible | Revenir dans le dépôt ; ce guide utilise les commandes Compose directes |

Si le démarrage dépasse 120 secondes sur une machine lente, consultez d’abord
les états et logs. Si les services progressent sans erreur, relancez la
commande d’attente avec un délai adapté. Ne créez pas de comptes SQL à la
main pour contourner une initialisation échouée et ne supprimez aucune donnée
comme premier réflexe.

## 15. Choix techniques et documentation

- Images officielles ; bases slim/Alpine adaptées aux services, tags pouvant évoluer.
- Worker multi-stage : compilation Maven/JDK séparée du runtime JRE.
- Applications non-root ; secrets locaux non versionnés.
- Redis authentifié ; PostgreSQL SCRAM-SHA-256 avec comptes administrateur, Worker et Result séparés.
- Deux volumes persistants et trois réseaux, dont le réseau Worker interne.
- Healthchecks et dépendances au démarrage, sans promesse de disponibilité permanente.
- Worker et Result limités à 256 Mio chacun, avec heap Java/old-space V8 encadrés séparément.
- Poll Gunicorn : un worker gthread et quatre threads, control socket désactivé.
- Result : `init: true`, docker-init/Tini pour la transmission des signaux et la récolte des enfants.

Le parcours local sur volumes/réseaux neufs et les trois builds sans cache
ont été validés le 4 décembre 2026 sur la machine de développement, avec
`.env` existant et bases Docker déjà locales. Ce n’est pas une validation
sur un deuxième ordinateur. Le setup a depuis été validé manuellement sur
main `5e3853f` après la PR #9, dans les conditions et limites du bilan ci-dessus.
Le système ne garantit pas exactly-once ;
les sondes ne redémarrent pas seules un conteneur ; SCRAM n’est pas le
chiffrement de tout le trafic et la segmentation n’est pas un pare-feu
orienté entre tous les services. L’arrêt avec Tini est amélioré, sans
implémentation démontrée d’une fermeture applicative complète de Result.

[Consulter la documentation technique complète](DOCUMENTATION_TECHNIQUE.md)
