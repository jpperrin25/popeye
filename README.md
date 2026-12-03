
# 🐳 POPEYE

> Conteneurisation et orchestration d'une application de vote distribuée.

- **Formation :** Epitech — Pre-MSc Informatique
- **Module :** T-DOP-501
- **Dépôt :** T-DOP-501-REN-5-1-popeye-5
- **Dernière mise à jour :** 3 décembre 2026 — README V3 — cinq services intégrés

![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat-square&logo=docker&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.14-3776AB?style=flat-square&logo=python&logoColor=white)
![Java](https://img.shields.io/badge/Java-25-ED8B00?style=flat-square)
![Maven](https://img.shields.io/badge/Maven-3.9-C71A36?style=flat-square&logo=apachemaven)
![Node.js](https://img.shields.io/badge/Node.js-24-339933?style=flat-square&logo=nodedotjs&logoColor=white)
![Redis](https://img.shields.io/badge/Redis-8-DC382D?style=flat-square&logo=redis&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18-4169E1?style=flat-square&logo=postgresql&logoColor=white)

---

## Sommaire

1. [Présentation du projet](#1-présentation-du-projet)
2. [Architecture applicative](#2-architecture-applicative)
3. [Technologies](#3-technologies)
4. [Organisation du dépôt](#4-organisation-du-dépôt)
5. [Prérequis](#5-prérequis)
6. [Workflow Git](#6-workflow-git)
7. [Dockerfile — Poll](#7-dockerfile--poll)
8. [Dockerfile — Worker](#8-dockerfile--worker)
9. [Dockerfile — Result](#9-dockerfile--result)
10. [Construction des images](#10-construction-des-images)
11. [Optimisation des contextes Docker](#11-optimisation-des-contextes-docker)
12. [Sécurisation des conteneurs](#12-sécurisation-des-conteneurs)
13. [Variables d'environnement](#13-variables-denvironnement)
14. [Supervision des services](#14-supervision-des-services)
15. [Orchestration Docker Compose](#15-orchestration-docker-compose)
16. [Tests et validation](#16-tests-et-validation)
17. [Diagnostic et dépannage](#17-diagnostic-et-dépannage)
18. [Journal de développement](#18-journal-de-développement)
19. [Feuille de route](#19-feuille-de-route)
20. [Références techniques](#20-références-techniques)
21. [PostgreSQL — laboratoire et configuration V3](#21-postgresql--laboratoire-et-configuration-v3)
22. [Préparation de la soutenance](#22-préparation-de-la-soutenance)
23. [Worker Java — intégration, sécurité et résilience](#23-worker-java--intégration-sécurité-et-résilience)
24. [Result — intégration et validation des cinq services](#24-result--intégration-et-validation-des-cinq-services)

---

## 1. Présentation du projet

Popeye est un projet de conteneurisation et d'orchestration
d'une application de vote distribuée composée de cinq services.

L'objectif est de construire une infrastructure applicative
reproductible, maintenable et sécurisée à l'aide de Docker
et Docker Compose.

Le code des applications est fourni dans le cadre du projet.
Le travail consiste principalement à construire les images,
configurer leur environnement d'exécution et orchestrer
les différents services.

### Objectifs pédagogiques

- Comprendre le fonctionnement des images et conteneurs Docker.
- Maîtriser les instructions d'un Dockerfile.
- Comprendre les couches et le cache Docker.
- Construire des images applicatives personnalisées.
- Mettre en œuvre une construction multi-stage.
- Optimiser les contextes de construction.
- Appliquer le principe du moindre privilège.
- Orchestrer plusieurs services avec Docker Compose.
- Configurer les réseaux et volumes Docker.
- Gérer les variables d'environnement et les secrets.
- Superviser la disponibilité des applications.
- Garantir la persistance des données.
- Tester et justifier les choix d'architecture.

### État actuel

Les trois images applicatives ont été construites.
Le durcissement non-root et l'inspection de leurs principales
permissions et métadonnées ont été réalisés.

Compose déploie les cinq services : Poll, Redis, Worker, PostgreSQL et Result.
La première validation fonctionnelle de bout en bout est achevée :
un vote navigateur est transmis, enregistré et affiché, puis modifié sans
doublon avec actualisation automatique de Result (journal 19.14–19.15).

Les expériences PostgreSQL (jusqu’à 17.48) sont conservées en section 21,
la phase Worker en section 23, et Result jusqu’à 19.15 en section 24.
Les résultats consignés datent des 1er au 3 décembre 2026, rapprochés des
fichiers actuels de `feature/result`. Cette consolidation ne rejoue pas les
expériences. La validation fonctionnelle ne clôt pas la livraison globale :
reconstruction finale sans cache, déploiement complet vierge, audit et
limites connues restent à traiter.

---

## 2. Architecture applicative

### 2.1. Vue d'ensemble

```mermaid
flowchart LR
    U["Utilisateur"]

    subgraph POPEYE["Architecture POPEYE"]
        P["Poll<br/>Python / Flask"]
        R["Redis<br/>File d'attente"]
        W["Worker<br/>Java"]
        DB[("PostgreSQL")]
        RES["Result<br/>Node.js"]

        P -->|Vote JSON| R
        R -->|BLPOP| W
        W -->|UPSERT| DB
        RES -->|SELECT| DB
    end

    U -->|Vote HTTP| P
    RES -->|Résultats Socket.IO| U
```

Le diagramme représente les cinq services désormais intégrés. Les échanges
jusqu’à Result sont validés ; le client actuel utilise Socket.IO sur HTTP
polling, sans preuve de transport WebSocket effectivement établi.

### 2.2. Fonctionnement

1. L'utilisateur vote depuis l'interface Poll.
2. Poll transmet le vote à Redis au format JSON.
3. Redis conserve le vote dans la liste `votes`.
4. Worker récupère le vote avec la commande `BLPOP`.
5. Worker enregistre ou actualise le vote dans PostgreSQL.
6. Result consulte les votes enregistrés dans PostgreSQL.
7. Socket.IO actualise les résultats dans le navigateur.

### 2.3. Responsabilités des services

| Service | Responsabilité |
|---|---|
| Poll | Collecter les votes des utilisateurs |
| Redis | Assurer la mise en file d'attente des votes |
| Worker | Traiter et enregistrer les votes |
| PostgreSQL | Assurer la persistance des données |
| Result | Afficher les résultats du sondage |

Cette architecture sépare la collecte, le traitement,
le stockage et la restitution des données.

---

## 3. Technologies

| Service | Technologie | Version | Port interne |
|---|---|---|---:|
| Poll | Python / Flask / Gunicorn | Python 3.14 | 80 |
| Redis | Redis | 8.x | 6379 |
| Worker | Java / Maven | Java 25 / Maven 3.9 | 80 |
| PostgreSQL | PostgreSQL | 18 | 5432 |
| Result | Node.js / Express | Node.js 24 | 80 |

### Images Docker

| Service | Image de base | Type |
|---|---|---|
| Poll | `python:3.14-slim` | Personnalisée |
| Worker — Build | `maven:3.9-eclipse-temurin-25` | Multi-stage |
| Worker — Runtime | `eclipse-temurin:25-jre` | Multi-stage |
| Result | `node:24-slim` | Personnalisée |
| Redis | `redis:8-alpine` | Déployée |
| PostgreSQL | `postgres:18-alpine` | Déployée |

Les deux services de données sont intégrés dans Compose. Les tags sont
flottants : les versions observées sont Redis 8.12.0 et PostgreSQL 18.7 ;
un nouveau téléchargement peut produire une autre révision.

---

## 4. Organisation du dépôt

```text
.
├── database/
│   ├── schema.sql
│   └── init-roles.sh
│
├── poll/
│   ├── .dockerignore
│   ├── Dockerfile
│   ├── README.md
│   ├── app.py
│   ├── wsgi.py
│   ├── requirements.txt
│   ├── static/
│   │   └── stylesheets/
│   │       └── style.css
│   └── templates/
│       └── index.html
│
├── worker/
│   ├── .dockerignore
│   ├── Dockerfile
│   ├── README.md
│   ├── pom.xml
│   └── src/
│       └── main/
│           └── java/
│               └── worker/
│                   └── Worker.java
│
├── result/
│   ├── .dockerignore
│   ├── Dockerfile
│   ├── README.md
│   ├── package.json
│   ├── package-lock.json
│   ├── server.js
│   └── views/
│       ├── app.js
│       ├── index.html
│       └── stylesheets/
│           └── style.css
│
├── compose.yaml
├── .env.example
├── .gitignore
└── README.md
```

Cette arborescence représente les fichiers utiles au projet.

Le fichier `compose.yaml` définit actuellement cinq services :
`redis`, `poll`, `postgres`, `worker` et `result`.

Les dépendances locales, caches et artefacts de compilation
ne doivent pas être versionnés.

---

## 5. Prérequis

### Parcours de lancement

1. Récupérer le dépôt et vérifier Docker/Compose avec les commandes ci-dessous.
2. Préparer `.env` à partir du modèle sans écraser un fichier existant :
   paramètres et génération locale des quatre secrets en section 13.
3. Vérifier la disponibilité des ports locaux 8081 et 8082, puis suivre
   le démarrage des cinq services en section 15.8.
4. Ouvrir Poll sur 8081 et Result sur 8082 ; vérifier les sondes et la
   cohérence SQL/Redis/affichage comme en sections 16 et 24.12.

Les scripts d’initialisation SQL/ACL ne sont rejoués que sur un stockage
vierge ; un volume existant exige une procédure de migration adaptée.
Ne pas supprimer les volumes pour forcer une réinitialisation.

### Outils nécessaires

- Git.
- Docker Engine ou Docker Desktop.
- Docker Compose V2.
- Une connexion Internet pour télécharger les images
  et les dépendances lors de la construction.

### Vérification de l'environnement

```bash
git --version
docker --version
docker compose version
docker info
```

### Récupération du projet

```bash
git clone https://github.com/EpitechMscProPromo2029/T-DOP-501-REN-5-1-popeye-5.git

cd T-DOP-501-REN-5-1-popeye-5
```

L'accès au dépôt nécessite les autorisations GitHub appropriées.

Python, Java, Maven et Node.js n'ont pas besoin d'être
installés directement sur la machine hôte pour construire
les applications avec Docker.

---

## 6. Workflow Git

Le projet utilise un Gitflow simplifié.

### 6.1. Organisation des branches

| Branche | Responsabilité |
|---|---|
| `main` | Versions stables et validées |
| `develop` | Intégration des fonctionnalités |
| `feature/*` | Développement des fonctionnalités |
| `fix/*` | Corrections |
| `test/*` | Tests et validation |
| `docs/*` | Documentation |

### 6.2. Cycle de développement

```mermaid
flowchart LR
    D["develop"] --> F["feature/*"]
    F --> C["Développement"]
    C --> T["Tests et validation"]
    T --> PR["Pull Request"]
    PR --> D
    D --> R["Validation globale"]
    R --> M["main"]
```

Les branches de fonctionnalité sont créées depuis `develop`.

Après validation, elles sont intégrées à `develop`
par une Pull Request.

La branche `main` reçoit uniquement les versions stables
après validation globale.

### 6.3. Convention de commits

```text
type(scope): description
```

| Type | Utilisation |
|---|---|
| feat | Nouvelle fonctionnalité |
| fix | Correction |
| build | Construction et infrastructure |
| docs | Documentation |
| refactor | Restructuration du code |
| test | Tests |

Exemples :

```text
build(popeye): initialize project structure
build(docker): add hardened application images
feat(compose): orchestrate application services
docs(readme): document Docker architecture
```

### 6.4. Création d'une branche

```bash
git switch develop
git pull --ff-only origin develop
git switch -c feature/dockerfiles
```

La branche de cette phase est `feature/result`, créée depuis `develop`
au merge Worker `6feb359` (PR 4). La PR PostgreSQL précédente avait été
fusionnée au commit `7fa010a` (PR 3), après la PR 2 (`ad23c37`).
La publication de la phase Result reste à réaliser après revue ; aucune
opération de publication ni aucun changement de branche n’est effectué
pendant cette consolidation.

### 6.5. Règles de propreté

- Ne pas développer directement sur `main`.
- Créer les branches au début de chaque chantier.
- Vérifier les modifications avant chaque commit.
- Sélectionner explicitement les fichiers à intégrer.
- Ne jamais versionner de secrets.
- Ne pas versionner les dépendances et artefacts locaux.
- Éviter les modifications destructives de l'historique.
- Maintenir la documentation à jour.

---

## 7. Dockerfile — Poll

### 7.1. Rôle

Poll est une application Python utilisant Flask.

Elle affiche le formulaire de vote et transmet les votes
à Redis.

Gunicorn est utilisé comme serveur WSGI de production.

### 7.2. Dépendances

| Dépendance | Version |
|---|---|
| Python | 3.14 |
| Flask | 3.1.3 |
| Redis — client Python | 8.1.0 |
| Gunicorn | 26.2.0 |

### 7.3. Dockerfile

Fichier : [`poll/Dockerfile`](poll/Dockerfile)

```dockerfile
FROM python:3.14-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 \
    --gid appgroup --no-create-home appuser

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY app.py wsgi.py ./
COPY templates/ ./templates/
COPY static/ ./static/

USER appuser

EXPOSE 80

CMD ["gunicorn", "--bind", "0.0.0.0:80", "--no-control-socket", "wsgi:app"]
```

#### Correction du socket de contrôle Gunicorn

Gunicorn 26.2.0 tentait de créer son socket de contrôle
dans le répertoire personnel de l'utilisateur appuser.

Cet utilisateur non-root a volontairement été créé
sans répertoire personnel.

L'option --no-control-socket désactive cette fonctionnalité
de contrôle non nécessaire au projet.

La correction permet de conserver :

- L'exécution non-root.
- L'absence de répertoire personnel.
- Le fonctionnement du serveur HTTP.
- Les endpoints de supervision.

Correction enregistrée dans le commit `dc8e11a`.

### 7.4. Justification des instructions

| Instruction | Justification |
|---|---|
| `FROM python:3.14-slim` | Image Python officielle allégée |
| `WORKDIR /app` | Répertoire de travail explicite |
| `PYTHONDONTWRITEBYTECODE` | Empêche la génération automatique des fichiers `.pyc` |
| `PYTHONUNBUFFERED` | Désactive la mise en mémoire tampon des sorties Python |
| `groupadd` | Création du groupe applicatif |
| `useradd` | Création d'un utilisateur non-root |
| `COPY requirements.txt` | Séparation des dépendances et des sources |
| `pip install --no-cache-dir` | Évite de conserver le cache pip |
| `COPY` explicites | Limite les fichiers intégrés à l'image |
| `USER appuser` | Exécution sans privilèges root |
| `EXPOSE 80` | Documentation du port applicatif |
| `CMD gunicorn` | Démarrage du serveur WSGI |

### 7.5. Optimisation du cache

Le fichier `requirements.txt` est copié avant les sources.

```mermaid
flowchart TD
    A["Image Python"] --> B["Configuration"]
    B --> C["Création utilisateur"]
    C --> D["requirements.txt"]
    D --> E["Installation des dépendances"]
    E --> F["Code applicatif"]
    F --> G["Utilisateur non-root"]
    G --> H["Démarrage Gunicorn"]
```

Une modification du code applicatif ne nécessite pas
systématiquement de réinstaller toutes les dépendances
si les couches précédentes restent inchangées.

### 7.6. Construction

```bash
docker build -t popeye-poll:1.0 ./poll
docker image ls popeye-poll
```

### 7.7. Sécurité

- Utilisateur : `appuser`.
- Groupe : `appgroup`.
- UID : `10001`.
- GID : `10001`.
- Code applicatif principal appartenant à root.
- Aucun mot de passe intégré au Dockerfile.

---

## 8. Dockerfile — Worker

### 8.1. Rôle

Worker est une application Java qui récupère les votes
depuis Redis et les enregistre dans PostgreSQL.

### 8.2. Dépendances

| Dépendance | Version |
|---|---|
| Java | 25 |
| Maven | 3.9 |
| JSON | 20260814 |
| Jedis | 8.0.1 |
| PostgreSQL JDBC | 42.7.13 |

### 8.3. Construction multi-stage

Worker utilise deux étapes de construction distinctes.

```mermaid
flowchart TD
    subgraph BUILD["Stage 1 — Builder"]
        A["Maven 3.9 + JDK 25"]
        B["pom.xml"]
        C["mvn dependency:go-offline"]
        D["Sources Java"]
        E["mvn package"]
        F["JAR avec dépendances"]

        A --> B --> C --> D --> E --> F
    end

    subgraph RUN["Stage 2 — Runtime"]
        G["Eclipse Temurin JRE 25"]
        H["worker.jar"]
        I["Utilisateur appuser"]
        J["java -jar worker.jar"]

        G --> H --> I --> J
    end

    F -->|COPY --from=builder| H
```

La première étape contient les outils de compilation.

La seconde contient l'environnement d'exécution Java
et le JAR compilé, sans récupérer l'environnement Maven
ni les sources Java du builder.

### 8.4. Dockerfile

Fichier : [`worker/Dockerfile`](worker/Dockerfile)

```dockerfile
# ==========================================
# STAGE 1 — BUILD
# ==========================================

FROM maven:3.9-eclipse-temurin-25 AS builder

WORKDIR /app

COPY pom.xml .

RUN mvn dependency:go-offline

COPY src/ ./src/

RUN mvn package


# ==========================================
# STAGE 2 — RUNTIME
# ==========================================

FROM eclipse-temurin:25-jre

WORKDIR /app

# Install HTTP healthcheck dependency
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-root application user
RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 \
    --gid appgroup --no-create-home appuser

# Copy compiled application
COPY --from=builder /app/target/worker-jar-with-dependencies.jar worker.jar

USER appuser

EXPOSE 80

CMD ["java", "-jar", "worker.jar"]
```

### 8.5. Justification des instructions

| Instruction | Justification |
|---|---|
| `AS builder` | Identifie l'étape de compilation |
| `COPY pom.xml` | Sépare les dépendances des sources |
| `mvn dependency:go-offline` | Précharge les dépendances et plugins Maven |
| `COPY src/` | Intègre les sources Java |
| `mvn package` | Compile et assemble l'application |
| Deuxième `FROM` | Crée une nouvelle étape d'exécution |
| `eclipse-temurin:25-jre` | Fournit l'environnement Java d'exécution |
| `apt-get update` | Actualise les index juste avant l’installation |
| `apt-get install --no-install-recommends curl` | Installe le client HTTP et ses dépendances nécessaires pour la sonde |
| `rm -rf /var/lib/apt/lists/*` | Retire les index APT dans la même couche |
| `groupadd` / `useradd` | Crée appuser/appgroup UID/GID 10001 sans home |
| `COPY --from=builder` | Transfère uniquement le JAR produit |
| `USER appuser` | Exécute Worker sans privilèges root |
| `EXPOSE 80` | Documente le port de supervision |
| `CMD ["java", "-jar", "worker.jar"]` | Forme exec, sans shell intermédiaire ; Java devient PID 1 après l’entrypoint hérité |

### 8.6. Avantages du multi-stage

- Séparation entre compilation et exécution.
- Absence de Maven dans l'image finale.
- Absence des sources Java du builder dans l'image finale.
- Réduction des composants inutiles à l'exécution.
- Amélioration de la maintenabilité.
- Construction indépendante du dossier `target/` local.

### 8.7. Vérification des images de base

```bash
docker manifest inspect maven:3.9-eclipse-temurin-25

docker manifest inspect eclipse-temurin:25-jre
```

Résultat du 1er décembre 2026 : les deux tags
ont été vérifiés avec succès.

### 8.8. Construction

```bash
docker build -t popeye-worker:1.0 ./worker
docker image ls popeye-worker
```

### 8.9. Artefact compilé

```text
/app/worker.jar
```

Taille observée lors de l'audit :

```text
3 356 071 octets
```

Le JAR contient l'application compilée et ses dépendances.

### 8.10. Sécurité

- Utilisateur : `appuser`.
- Groupe : `appgroup`.
- UID : `10001`.
- GID : `10001`.
- JAR appartenant à root.
- Compte non-root créé uniquement dans le stage runtime.
- Aucun mot de passe intégré au Dockerfile.

### 8.11. Runtime et reconstruction de la phase Worker

Le build du 2 décembre et l’audit de l’entrypoint Temurin sont détaillés
en [23.2](#232-runtime-temurin-et-reconstruction). Le runtime contient
désormais curl pour vérifier HTTP depuis le conteneur ; Maven et javac
restent absents. Cette reconstruction utilisait le cache Maven : elle
ne remplace pas une nouvelle validation finale complète sans cache.

---

## 9. Dockerfile — Result

### 9.1. Rôle

Result est une application Node.js utilisant Express
et Socket.IO.

Elle récupère les votes enregistrés dans PostgreSQL
et actualise les résultats dans le navigateur.

### 9.2. Dépendances déclarées

| Dépendance | Version déclarée |
|---|---|
| Node.js | 24 |
| Express | ^5.2.1 |
| Async | ^3.2.6 |
| pg | ^8.23.0 |
| Socket.IO | ^4.8.4 |

Les versions effectivement installées sont déterminées
par le fichier `package-lock.json`.

### 9.3. Dockerfile

Fichier : [`result/Dockerfile`](result/Dockerfile)

```dockerfile
FROM node:24-slim

WORKDIR /app

ENV NODE_ENV=production

COPY package.json package-lock.json ./

RUN npm ci --omit=dev

COPY server.js ./
COPY views/ ./views/

USER node

EXPOSE 80

CMD ["node", "server.js"]
```

### 9.4. Justification des instructions

| Instruction | Justification |
|---|---|
| `FROM node:24-slim` | Image Node.js officielle allégée |
| `WORKDIR /app` | Répertoire de travail explicite |
| `NODE_ENV=production` | Configuration de production |
| `COPY package.json` | Déclaration des dépendances |
| `COPY package-lock.json` | Conservation des versions verrouillées |
| `npm ci` | Installation conforme au lockfile |
| `--omit=dev` | Exclusion des dépendances de développement |
| `COPY server.js` | Intégration du serveur |
| `COPY views/` | Intégration de l'interface utilisateur |
| `USER node` | Utilisation du compte non-root existant |
| `EXPOSE 80` | Documentation du port applicatif |
| `CMD node server.js` | Démarrage direct du serveur |

### 9.5. npm install et npm ci

| Critère | npm install | npm ci |
|---|---|---|
| Installation depuis le lockfile | Selon sa compatibilité | Stricte |
| Modification possible du lockfile | Oui | Non |
| Lockfile obligatoire | Non | Oui |
| Installation reproductible | Moins stricte | Préférable |
| Utilisation dans un Dockerfile | Possible | Recommandée ici |

### 9.6. Construction

```bash
docker build -t popeye-result:1.0 ./result
docker image ls popeye-result
```

### 9.7. Sécurité

L'image officielle Node.js fournit déjà un utilisateur
non-root nommé `node`.

Il n'est donc pas nécessaire de créer un compte supplémentaire.

- Utilisateur : `node`.
- Groupe : `node`.
- UID : `1000`.
- GID : `1000`.
- Code applicatif principal appartenant à root.
- Aucun mot de passe intégré au Dockerfile.

### 9.8. Intégration et audit Result du 3 décembre

Le Dockerfile précédent est conservé sans modification. Node.js 24.23.0,
le processus PID 1 non-root, les dépendances installées et l’entrypoint
ont été audités. Result utilise désormais le compte SQL `popeye_result`,
la publication locale 8082 et un healthcheck fetch natif. Le runtime,
la mémoire et les preuves de validation sont détaillés en section 24.

---

## 10. Construction des images

### 10.1. Construction standard

Depuis la racine du projet :

```bash
docker build -t popeye-poll:1.0 ./poll

docker build -t popeye-worker:1.0 ./worker

docker build -t popeye-result:1.0 ./result
```

### 10.2. Résultats des premiers builds

Date : 1er décembre 2026.

| Image | Étapes | Durée | Disk usage | Content size |
|---|---:|---:|---:|---:|
| Poll | 12/12 | 8,1 s | 198 Mo | 47,6 Mo |
| Worker | 15/15 | 43,1 s | 505 Mo | 127 Mo |
| Result | 11/11 | 10,8 s | 357 Mo | 86,1 Mo |

Les trois constructions initiales ont réussi.

### Identifiants des premières images

| Image | Identifiant |
|---|---|
| `popeye-poll:1.0` | `f0bff93eb9a4` |
| `popeye-worker:1.0` | `641dc99aaa25` |
| `popeye-result:1.0` | `6d293e7ccfd1` |

Ces identifiants et mesures correspondent aux premiers
builds, avant l'ajout des utilisateurs non-root.

Ils sont conservés à titre historique et ne représentent
pas nécessairement les images actuellement taguées `1.0`.

### 10.3. Analyse du build Worker

| Étape | Durée observée |
|---|---:|
| Préparation de l'image Maven | 9,5 s |
| Préparation de l'image JRE | 6,8 s |
| Résolution des dépendances | 25,3 s |
| Compilation et assemblage | 3,8 s |
| Export de l'image | 2,9 s |

Certaines étapes s'exécutent en parallèle.

La résolution des dépendances Maven représente la partie
la plus longue du premier build.

Cette observation justifie la séparation du `pom.xml`
et des sources Java afin de favoriser la réutilisation
du cache Docker.

### 10.4. Affichage des images

```bash
docker image ls --filter "reference=popeye-*"
```

Les valeurs `Disk usage` et `Content size` correspondent
aux métriques affichées par Docker.

Elles peuvent varier selon les images de base, le cache,
les couches partagées et l'environnement de construction.

### 10.5. Reconstruction sans cache

```bash
docker build --no-cache -t popeye-poll:1.0 ./poll

docker build --no-cache -t popeye-worker:1.0 ./worker

docker build --no-cache -t popeye-result:1.0 ./result
```

L'option `--no-cache` empêche la réutilisation des couches
du cache de construction.

L'option `--pull` peut être ajoutée pour demander à Docker
de vérifier la disponibilité d'une version plus récente
des images de base.

Les reconstructions sans cache sont consignées ci-dessous ; une validation
complète des cinq services reste nécessaire avant livraison.

---

### Validation des constructions sans cache

Les trois images applicatives ont été reconstruites
sans utiliser le cache de construction Docker.

```bash
docker build --no-cache -t popeye-poll:1.0 ./poll
docker build --no-cache -t popeye-worker:1.0 ./worker
docker build --no-cache -t popeye-result:1.0 ./result
```

| Image | Durée observée | Résultat |
|---|---:|---|
| Poll | 6,4 s | Succès |
| Worker | 34,8 s | Succès |
| Result | 4,1 s | Succès |

Ces mesures correspondent aux Dockerfiles validés
avant l'intégration de Docker Compose.

Une nouvelle validation complète sera réalisée
avant la livraison finale.

L'option --no-cache désactive la réutilisation
du cache de construction.

Elle ne force pas le téléchargement d'une nouvelle
version des images de base, contrairement à --pull.


## 11. Optimisation des contextes Docker

### 11.1. Principe

Le fichier `.dockerignore` permet d'exclure certains fichiers
du contexte transmis au moteur de construction Docker.

Chaque application possède son propre contexte de build.

| Application | Contexte |
|---|---|
| Poll | `./poll` |
| Worker | `./worker` |
| Result | `./result` |

### 11.2. Différence entre Git et Docker

| Critère | .gitignore | .dockerignore |
|---|---|---|
| Utilisé par | Git | Docker |
| Exclusion du suivi Git | Oui | Non |
| Exclusion du contexte Docker | Non | Oui |
| Réduction du contexte de build | Non | Oui |
| Protection contre les inclusions accidentelles | Git | Docker |

Ces deux mécanismes sont complémentaires.

### 11.3. Poll

Fichier : [`poll/.dockerignore`](poll/.dockerignore)

```text
__pycache__/
**/__pycache__/
*.pyc
*.pyo
.venv/
venv/
.pytest_cache/
.env
.env.*
.git/
*.log
README.md
```

### 11.4. Worker

Fichier : [`worker/.dockerignore`](worker/.dockerignore)

```text
target/
.idea/
.vscode/
.env
.env.*
.git/
*.log
README.md
```

Le dossier `target/` est exclu afin de garantir
que le JAR utilisé dans l'image est compilé dans Docker.

### 11.5. Result

Fichier : [`result/.dockerignore`](result/.dockerignore)

```text
node_modules/
npm-debug.log*
coverage/
.env
.env.*
.git/
*.log
README.md
```

Le dossier `node_modules/` local est exclu.

Les dépendances sont installées directement dans l'image
avec `npm ci --omit=dev`.

### 11.6. Bénéfices

- Réduction des fichiers transmis au moteur Docker.
- Exclusion des caches et artefacts locaux.
- Limitation des inclusions accidentelles.
- Séparation entre environnement local et conteneur.
- Amélioration de la reproductibilité.
- Protection complémentaire des fichiers sensibles.

---

## 12. Sécurisation des conteneurs

### 12.1. Principe du moindre privilège

Les applications ne doivent disposer que des permissions
nécessaires à leur fonctionnement.

Les trois images applicatives utilisent désormais
des utilisateurs non-root.

| Service | Utilisateur | UID | GID |
|---|---|---:|---:|
| Poll | appuser | 10001 | 10001 |
| Worker | appuser | 10001 | 10001 |
| Result | node | 1000 | 1000 |

Les opérations d'installation et de préparation nécessitant
des permissions élevées sont effectuées pendant le build.

L'instruction `USER` définit ensuite l'utilisateur
par défaut du conteneur.

### 12.2. Vérification des utilisateurs

```bash
for service in poll worker result; do
    echo "===== $service ====="
    docker run --rm --network none \
        --entrypoint id "popeye-$service:1.0"
done
```

Résultat observé :

```text
===== poll =====
uid=10001(appuser) gid=10001(appgroup) groups=10001(appgroup)

===== worker =====
uid=10001(appuser) gid=10001(appgroup) groups=10001(appgroup)

===== result =====
uid=1000(node) gid=1000(node) groups=1000(node)
```

**Statut : validé.**

### 12.3. Vérification des ports non privilégiés

Les trois applications utilisent le port interne 80.

Traditionnellement, les ports inférieurs à 1024 peuvent
nécessiter des privilèges particuliers sous Linux.

Le paramètre suivant permet de vérifier le premier port
accessible sans privilège dans l'espace réseau testé.

```bash
for service in poll worker result; do
    echo "===== $service ====="
    docker run --rm --network none \
        --entrypoint cat "popeye-$service:1.0" \
        /proc/sys/net/ipv4/ip_unprivileged_port_start
done
```

Résultat observé :

```text
===== poll =====
0
===== worker =====
0
===== result =====
0
```

La valeur `0` permet aux utilisateurs non-root
d'écouter sur le port 80 dans les environnements testés.

Aucun privilège supplémentaire n'est nécessaire
pour cette raison dans ces environnements.

Le démarrage réel non-root est confirmé pour Poll et Worker sous Compose ;
Le démarrage réel non-root de Result est également validé (section 24).

### 12.4. Vérification des permissions

```bash
for service in poll worker result; do
    echo "===== $service ====="
    docker run --rm --network none \
        --entrypoint ls "popeye-$service:1.0" \
        -la /app
done
```

Principaux résultats observés :

```text
Poll :
drwxr-xr-x root root /app
-rw-rw-r-- root root app.py
-rw-rw-r-- root root requirements.txt
-rw-rw-r-- root root wsgi.py

Worker :
drwxr-xr-x root root /app
-rw-r--r-- root root worker.jar

Result :
drwxr-xr-x root root /app
drwxr-xr-x root root node_modules
-rw-rw-r-- root root package.json
-rw-rw-r-- root root package-lock.json
-rw-rw-r-- root root server.js
```

Les fichiers principaux appartiennent à root.

Les utilisateurs applicatifs disposent des permissions
de lecture nécessaires, sans droit d'écriture ordinaire
sur ces fichiers.

### 12.5. Comprendre les permissions Linux

Exemple :

```text
-rw-rw-r--
```

| Segment | Signification |
|---|---|
| `-` | Fichier ordinaire |
| `rw-` | Lecture et écriture pour le propriétaire |
| `rw-` | Lecture et écriture pour le groupe |
| `r--` | Lecture seule pour les autres utilisateurs |

Le compte applicatif ne fait pas partie du groupe root.

Il utilise donc les permissions attribuées aux autres
utilisateurs pour accéder à ces fichiers.

### 12.6. Inspection des métadonnées Docker

```bash
for service in poll worker result; do
    echo "===== $service ====="
    docker image inspect "popeye-$service:1.0" \
        --format 'User={{.Config.User}} Cmd={{json .Config.Cmd}} Ports={{json .Config.ExposedPorts}}'
done
```

Résultat observé :

```text
===== poll =====
User=appuser Cmd=["gunicorn","--bind","0.0.0.0:80","wsgi:app"] Ports={"80/tcp":{}}

===== worker =====
User=appuser Cmd=["java","-jar","worker.jar"] Ports={"80/tcp":{}}

===== result =====
User=node Cmd=["node","server.js"] Ports={"80/tcp":{}}
```

Cette sortie historique précède la correction Gunicorn. Le Dockerfile Poll
actuel ajoute `--no-control-socket` (section 7) ; les utilisateurs et ports
restent identiques.

### 12.7. EXPOSE et publication des ports

L'instruction suivante :

```dockerfile
EXPOSE 80
```

documente le port utilisé par l'application.

Elle ne publie pas automatiquement ce port sur la machine
hôte.

Poll est publié par Compose sur `127.0.0.1:8081:80`.
Result est publié sur `127.0.0.1:8082:80` ; Redis, PostgreSQL et Worker
ne publient aucun port hôte.

### 12.8. Mesures de sécurité appliquées

- [x] Images Python et Node.js allégées.
- [x] Construction multi-stage pour Java.
- [x] Copie explicite des fichiers applicatifs.
- [x] Installation Node.js conforme au lockfile.
- [x] Suppression du cache pip lors de l'installation.
- [x] Séparation des dépendances et des sources.
- [x] Création des trois `.dockerignore`.
- [x] Configuration des utilisateurs non-root.
- [x] Vérification des UID et GID.
- [x] Vérification du paramètre réseau des ports.
- [x] Vérification des permissions principales.
- [x] Inspection des métadonnées des images.
- [x] Absence de mot de passe dans les Dockerfiles inspectés.

### 12.9. Mesures restant à valider

- [ ] Contrôle complet de l'absence de secrets dans Git.
- [x] Reconstructions sans cache consignées le 1er décembre 2026.
- [x] Démarrage réel non-root de Poll, Worker et Result validé.
- [ ] Vérification récursive des permissions si nécessaire.
- [ ] Isolation réseau des services.
- [ ] Durcissement des options Docker Compose.
- [ ] Validation fonctionnelle de l'infrastructure.

---

## 13. Variables d'environnement

### 13.1. Gestion des secrets

Aucun mot de passe réel ne doit être enregistré
dans le dépôt Git.

Le fichier `.env.example` fournit un modèle
de configuration.

Le fichier `.env` contient les valeurs locales
et doit rester exclu de Git.

### 13.2. Préparation de la configuration

Si le fichier `.env` n'existe pas encore :

```bash
cp -n .env.example .env
```

Renseigner ensuite les valeurs nécessaires dans `.env`.

Compose transmet explicitement les variables utiles à chaque service.
Le fichier `.env` sert à l’interpolation ; sa présence ne transmet pas
automatiquement toutes ses variables aux conteneurs.

### 13.3. Poll

| Variable | Rôle |
|---|---|
| `REDIS_HOST` | Adresse du serveur Redis |
| `REDIS_PASSWORD` | Facultative dans le code ; obligatoire dans le Compose actuel |
| `OPTION_A` | Première option du sondage |
| `OPTION_B` | Deuxième option du sondage |
| `OPTION_C` | Troisième option du sondage |
| `OPTION_D` | Quatrième option du sondage |

### 13.4. Worker

| Variable | Rôle |
|---|---|
| `REDIS_HOST` | Adresse du serveur Redis |
| `REDIS_PASSWORD` | Facultative dans le code ; obligatoire dans le Compose actuel |
| `POSTGRES_HOST` | Adresse de PostgreSQL |
| `POSTGRES_PORT` | Port de PostgreSQL |
| `POSTGRES_DB` | Nom de la base |
| `POSTGRES_USER` | Utilisateur PostgreSQL |
| `POSTGRES_PASSWORD` | Mot de passe PostgreSQL |

### 13.5. Result

| Variable | Rôle |
|---|---|
| `POSTGRES_HOST` | Adresse de PostgreSQL |
| `POSTGRES_PORT` | Port de PostgreSQL |
| `POSTGRES_DB` | Nom de la base |
| `POSTGRES_USER` | Utilisateur PostgreSQL |
| `POSTGRES_PASSWORD` | Mot de passe PostgreSQL |

Pour Result, Compose alimente `POSTGRES_USER` et `POSTGRES_PASSWORD`
avec `POSTGRES_RESULT_USER` et `POSTGRES_RESULT_PASSWORD` du fichier local.
Le code Node.js reçoit ainsi le compte de lecture seule, sans secret admin.
`NODE_OPTIONS="--max-old-space-size=128"` règle l’ancienne génération V8 ;
la limite mémoire globale est définie séparément au niveau du service.

### 13.6. Vérification Git

```bash
git check-ignore -v .env

git ls-files .env
```

Le fichier `.env` doit être ignoré.

La deuxième commande ne doit retourner aucun fichier.

Ces contrôles ne remplacent pas une vérification
complète de l'historique Git et des autres fichiers.

---

### Création sécurisée du fichier .env

Le fichier .env contient les paramètres locaux et les secrets
nécessaires au déploiement.

Il ne doit jamais être versionné.

Depuis la racine du projet, sur une installation vierge :

```bash
(
    set -e
    umask 077
    set -o noclobber

    redis_password=$(openssl rand -hex 32)
    postgres_password=$(openssl rand -hex 32)
    worker_password=$(openssl rand -hex 32)
    result_password=$(openssl rand -hex 32)

    cat > .env <<EOF
# Redis
REDIS_HOST=redis
REDIS_PASSWORD=${redis_password}

# PostgreSQL
POSTGRES_HOST=postgres
POSTGRES_PORT=5432
POSTGRES_DB=popeye
POSTGRES_USER=popeye
POSTGRES_PASSWORD=${postgres_password}
POSTGRES_WORKER_USER=popeye_worker
POSTGRES_WORKER_PASSWORD=${worker_password}
POSTGRES_RESULT_USER=popeye_result
POSTGRES_RESULT_PASSWORD=${result_password}

# Poll
OPTION_A=Ansible
OPTION_B=Chef
OPTION_C=Puppet
OPTION_D=SaltStack
EOF
)
```

Cette méthode permet :

- La génération de quatre secrets indépendants (Redis, admin, Worker, Result).
- L'utilisation de 32 octets aléatoires par secret.
- La création du fichier avec des permissions 0600.
- La protection contre l'écrasement d'un fichier existant.
- L'absence de mot de passe réel dans le dépôt Git.

Vérifications :

```bash
ls -l .env
git check-ignore -v .env
git ls-files -- .env '.env.*'
docker compose config --quiet
```

Seul .env.example doit être versionné parmi les fichiers
d'environnement.

Les secrets transmis par les variables d'environnement
ou les arguments du processus restent accessibles aux
administrateurs Docker.

Cette configuration est adaptée au déploiement local
du projet, mais ne constitue pas un coffre-fort de secrets.


## 14. Supervision des services

### 14.1. Endpoints disponibles

Les trois applications fournissent deux endpoints HTTP.

| Endpoint | Fonction |
|---|---|
| `/healthz` | Vérifie la disponibilité du serveur HTTP |
| `/readyz` | Vérifie la disponibilité des dépendances |

### 14.2. Liveness et readiness

La liveness indique si le processus applicatif répond.

La readiness indique si l'application est prête
à remplir sa fonction avec ses dépendances.

Un serveur HTTP peut répondre correctement sans être
encore prêt à traiter les opérations métier.

### 14.3. Dépendances vérifiées

| Application | Vérification de readiness |
|---|---|
| Poll | Redis PING |
| Worker | Redis et PostgreSQL |
| Result | PostgreSQL SELECT 1 |

Les sondes Compose des cinq services sont configurées.
Worker vérifie Redis avec une connexion Jedis de sonde indépendante et
PostgreSQL avec `dbConn.isValid(2)`. Result utilise fetch natif Node.js
sur `/readyz`, qui vérifie PostgreSQL avec `SELECT 1`.

---

## 15. Orchestration Docker Compose

**Statut : cinq services intégrés ; première validation fonctionnelle de bout en bout achevée, livraison globale encore à valider.**

### 15.1. Architecture cible

```mermaid
flowchart TB
    U["Machine hôte / Navigateur"]

    subgraph COMPOSE["Docker Compose"]
        P["Poll"]
        RES["Result"]
        R["Redis"]
        W["Worker"]
        DB[("PostgreSQL")]
        VR[("Volume Redis")]
        VP[("Volume PostgreSQL")]

        P --> R
        R --> W
        W --> DB
        RES --> DB
        R --- VR
        DB --- VP
    end

    U --> P
    U --> RES
```

### 15.2. Objectifs

- [x] Construire les trois images applicatives.
- [x] Déployer Poll et Redis.
- [x] Valider la résolution DNS interne.
- [x] Configurer l'authentification Redis.
- [x] Configurer la persistance Redis.
- [x] Configurer les healthchecks Poll et Redis.
- [x] Gérer la dépendance de démarrage de Poll.
- [x] Déployer PostgreSQL.
- [x] Initialiser PostgreSQL avec database/schema.sql.
- [x] Configurer la persistance PostgreSQL.
- [x] Intégrer Worker.
- [x] Intégrer Result. Première validation fonctionnelle (19.15).
- [x] Valider les cinq services ensemble. Première validation fonctionnelle (19.15).
- [x] Réaliser les tests de bout en bout. Première validation fonctionnelle (19.15).

### 15.3. Réseau

Les services communiquent à travers le réseau Docker.

La résolution DNS interne permet aux applications
d'utiliser les noms des services.

Redis et PostgreSQL ne doivent pas être directement
exposés sur la machine hôte pour le fonctionnement normal.

### 15.4. Persistance

Deux volumes persistants sont configurés :

- Redis : stockage de la file de votes, validé.
- PostgreSQL : stockage durable des votes, validé après recréation contrôlée.

Les données doivent être conservées indépendamment
du cycle de vie des conteneurs.


### 15.5. Configuration Compose actuelle

Statut : cinq services déployés. Configuration reproduite depuis `compose.yaml` :

```yaml
name: popeye

services:

  # ==========================================
  # REDIS — File d'attente des votes
  # ==========================================

  redis:
    image: redis:8-alpine

    command:
      - redis-server
      - --requirepass
      - ${REDIS_PASSWORD:?REDIS_PASSWORD is required}
      - --appendonly
      - "yes"
      - --appendfsync
      - everysec

    environment:
      REDISCLI_AUTH: ${REDIS_PASSWORD:?REDIS_PASSWORD is required}

    volumes:
      - redis_data:/data

    healthcheck:
      test: ["CMD-SHELL", "redis-cli ping | grep -qx PONG"]
      interval: 10s
      timeout: 3s
      retries: 5
      start_period: 5s


  # ==========================================
  # POLL — Interface de vote
  # ==========================================

  poll:
    build:
      context: ./poll
      dockerfile: Dockerfile

    image: popeye-poll:1.0

    ports:
      - "127.0.0.1:8081:80"

    environment:

      # Connexion Redis
      REDIS_HOST: redis
      REDIS_PASSWORD: ${REDIS_PASSWORD:?REDIS_PASSWORD is required}

      # Options de vote
      OPTION_A: ${OPTION_A:-Ansible}
      OPTION_B: ${OPTION_B:-Chef}
      OPTION_C: ${OPTION_C:-Puppet}
      OPTION_D: ${OPTION_D:-SaltStack}

    depends_on:
      redis:
        condition: service_healthy

    healthcheck:
      test:
        - CMD
        - python
        - -c
        - "import urllib.request; urllib.request.urlopen('http://127.0.0.1:80/readyz', timeout=2).close()"

      interval: 10s
      timeout: 3s
      retries: 5
      start_period: 5s


  # ==========================================
  # POSTGRESQL — Stockage durable des votes
  # ==========================================

  postgres:
    image: postgres:18-alpine

    environment:

      # Compte administrateur PostgreSQL
      POSTGRES_DB: ${POSTGRES_DB:?POSTGRES_DB is required}
      POSTGRES_USER: ${POSTGRES_USER:?POSTGRES_USER is required}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?POSTGRES_PASSWORD is required}

      # Compte Worker — Lecture et écriture
      POSTGRES_WORKER_USER: ${POSTGRES_WORKER_USER:?POSTGRES_WORKER_USER is required}
      POSTGRES_WORKER_PASSWORD: ${POSTGRES_WORKER_PASSWORD:?POSTGRES_WORKER_PASSWORD is required}

      # Compte Result — Lecture seule
      POSTGRES_RESULT_USER: ${POSTGRES_RESULT_USER:?POSTGRES_RESULT_USER is required}
      POSTGRES_RESULT_PASSWORD: ${POSTGRES_RESULT_PASSWORD:?POSTGRES_RESULT_PASSWORD is required}

      # Authentification des connexions réseau
      POSTGRES_HOST_AUTH_METHOD: scram-sha-256

      # Politique d'authentification à l'initialisation
      POSTGRES_INITDB_ARGS: "--auth-host=scram-sha-256 --auth-local=trust"

    volumes:

      # Persistance compatible avec PostgreSQL 18
      - postgres_data:/var/lib/postgresql

      # Étape 1 — Initialisation du schéma SQL
      - ./database/schema.sql:/docker-entrypoint-initdb.d/01-schema.sql:ro

      # Étape 2 — Initialisation des rôles et privilèges
      - ./database/init-roles.sh:/docker-entrypoint-initdb.d/02-init-roles.sh:ro

    healthcheck:

      # Vérification SQL avec authentification réelle
      test:
        - CMD-SHELL
        - >-
          PGPASSWORD="$${POSTGRES_PASSWORD}"
          psql
          -h 127.0.0.1
          -p 5432
          -U "$${POSTGRES_USER}"
          -d "$${POSTGRES_DB}"
          -w
          -v ON_ERROR_STOP=1
          -Atqc "SELECT 1;"

      interval: 10s
      timeout: 3s
      retries: 5
      start_period: 30s


  # ==========================================
  # WORKER — Traitement des votes
  # ==========================================

  worker:
    build:
      context: ./worker
      dockerfile: Dockerfile

    image: popeye-worker:1.0

    environment:

      # Connexion Redis
      REDIS_HOST: redis
      REDIS_PASSWORD: ${REDIS_PASSWORD:?REDIS_PASSWORD is required}

      # Connexion PostgreSQL
      POSTGRES_HOST: postgres
      POSTGRES_PORT: "5432"
      POSTGRES_DB: ${POSTGRES_DB:?POSTGRES_DB is required}

      # Compte applicatif — Privilèges restreints
      POSTGRES_USER: ${POSTGRES_WORKER_USER:?POSTGRES_WORKER_USER is required}
      POSTGRES_PASSWORD: ${POSTGRES_WORKER_PASSWORD:?POSTGRES_WORKER_PASSWORD is required}

      # Configuration mémoire de la JVM
      JAVA_TOOL_OPTIONS: "-Xms32m -Xmx128m"

    # Limite mémoire du conteneur
    mem_limit: 256m

    # Redémarrage automatique en cas d'échec
    restart: "on-failure:5"

    # Attente des dépendances opérationnelles
    depends_on:
      redis:
        condition: service_healthy
      postgres:
        condition: service_healthy

    healthcheck:

      # Vérification HTTP de la disponibilité applicative
      test:
        - CMD
        - curl
        - --fail
        - --silent
        - --show-error
        - --max-time
        - "3"
        - http://127.0.0.1:80/readyz

      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s


  # ==========================================
  # RESULT — Visualisation des résultats
  # ==========================================

  result:
    build:
      context: ./result
      dockerfile: Dockerfile

    image: popeye-result:1.0

    # Publication locale de l'interface web
    ports:
      - "127.0.0.1:8082:80"

    environment:

      # Connexion PostgreSQL
      POSTGRES_HOST: postgres
      POSTGRES_PORT: "5432"
      POSTGRES_DB: ${POSTGRES_DB:?POSTGRES_DB is required}

      # Compte applicatif — Lecture seule
      POSTGRES_USER: ${POSTGRES_RESULT_USER:?POSTGRES_RESULT_USER is required}
      POSTGRES_PASSWORD: ${POSTGRES_RESULT_PASSWORD:?POSTGRES_RESULT_PASSWORD is required}

      # Limitation de l'ancienne génération du heap V8
      NODE_OPTIONS: "--max-old-space-size=128"

    # Limite mémoire du conteneur
    mem_limit: 256m

    # Redémarrage automatique en cas d'échec
    restart: "on-failure:5"

    # Attente de PostgreSQL opérationnel
    depends_on:
      postgres:
        condition: service_healthy

    healthcheck:

      # Vérification HTTP native Node.js sans dépendance supplémentaire
      test:
        - CMD
        - node
        - -e
        - >-
          fetch('http://127.0.0.1:80/readyz',
          {signal: AbortSignal.timeout(3000)})
          .then(r => process.exit(r.ok ? 0 : 1))
          .catch(() => process.exit(1))

      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s


# ==========================================
# VOLUMES — Persistance des données
# ==========================================

volumes:

  # Stockage persistant de la file Redis
  redis_data:
    name: popeye_redis_data

  # Stockage persistant de PostgreSQL
  postgres_data:
    name: popeye_postgres_data
```

### 15.6. Justification des choix Compose

| Configuration | Justification |
|---|---|
| name: popeye | Nom explicite du projet Compose |
| redis:8-alpine | Image officielle Redis |
| requirepass | Authentification obligatoire |
| appendonly yes | Activation permanente de l'AOF |
| appendfsync everysec | Compromis entre durabilité et performances |
| REDISCLI_AUTH | Authentification du client Redis |
| redis_data:/data | Persistance indépendante du conteneur |
| build.context | Contextes dédiés à Poll, Worker et Result |
| 127.0.0.1:8081:80 | Accès local à l'interface de vote |
| service_healthy | Poll attend Redis ; Worker attend Redis/PostgreSQL ; Result attend PostgreSQL |
| urllib.request | Sonde HTTP sans dépendance supplémentaire |
| Variables obligatoires | Refus du déploiement si le secret est absent |
| Result `POSTGRES_USER` / `POSTGRES_PASSWORD` | Variables alimentées par les valeurs du compte Result dédié |
| `NODE_OPTIONS`, `mem_limit` | Limite de l’ancienne génération V8 et limite globale du conteneur |
| fetch natif /readyz | Sonde Result sans installation de curl ni wget |
| `on-failure:5` | Reprise après sortie en erreur pour Worker et Result ; distincte du healthcheck |

### 15.7. Réseau Docker

Le réseau bridge popeye_default est automatiquement créé
par Docker Compose.

Les services utilisent leurs noms DNS internes pour communiquer.

Poll et Worker accèdent à Redis via `redis:6379`. Worker utilise
`postgres:5432` pour JDBC et son port 80 interne pour les sondes HTTP.

Redis ne possède aucun port publié sur la machine hôte.

### 15.8. Déploiement

Après préparation du fichier .env :

```bash
docker compose config --quiet
docker compose up -d --build --wait --wait-timeout 90
docker compose ps -a
```

Interfaces : [Poll](http://127.0.0.1:8081) et [Result](http://127.0.0.1:8082).
Le port 8082 ne peut pas être publié simultanément par Result LAB et
Result principal ; vérifier l’occupant avant le déploiement.
Le démarrage ci-dessus est une procédure volontaire, pas une commande
exécutée pendant cette mise à jour documentaire.

### 15.9. Persistance Redis

La configuration initiale ne comportait aucun volume persistant.

Une migration contrôlée a été réalisée afin de conserver
le vote déjà présent :

1. Audit de la configuration Redis.
2. Création d'une sauvegarde RDB avec BGSAVE.
3. Export de dump.rdb hors du dépôt.
4. Calcul et vérification de son empreinte SHA-256.
5. Création du volume popeye_redis_data.
6. Restauration du fichier avec les permissions appropriées.
7. Vérification du fichier avec redis-check-rdb.
8. Recréation du conteneur Redis.
9. Vérification de la conservation du vote.
10. Activation de l'AOF à chaud.
11. Vérification des fichiers AOF.
12. Configuration permanente dans Compose.
13. Nouveau test de recréation.

### 15.10. RDB et AOF

| Critère | RDB | AOF |
|---|---|---|
| Principe | Instantané des données | Journal des écritures |
| Persistance | Périodique | Selon la politique fsync |
| Avantage | Sauvegarde compacte | Réduction de la fenêtre de perte |
| Limite | Perte possible depuis le dernier instantané | Coût supplémentaire des écritures |

Redis utilise un AOF composé de plusieurs fichiers.

Fichiers observés dans /data/appendonlydir :

- appendonly.aof.1.base.rdb : 175 octets.
- appendonly.aof.1.incr.aof : 0 octet.
- appendonly.aof.manifest : 102 octets.

Le fichier incrémental était vide lors de l'audit,
car aucune nouvelle écriture n'avait été effectuée.

### 15.11. Validation de la persistance

La recréation forcée du conteneur a confirmé :

- Le changement de l'identifiant du conteneur.
- Le chargement des données depuis l'AOF.
- La restauration d'une clé.
- La conservation du vote.
- Le maintien de l'authentification.
- Le maintien de la configuration appendfsync everysec.

Temps de chargement AOF observé : 0,002 seconde.

Ce test valide la recréation du conteneur.
Il ne constitue pas un test de panne matérielle.

### 15.12. Avertissement relatif au volume

Le volume Redis a été créé manuellement pendant
l'expérience de migration.

Docker Compose signale donc que ce volume n'a pas
été créé par Compose.

Cet avertissement est non bloquant.

Le volume reste déclaré sans external:true afin de
permettre sa création automatique sur une machine vierge.

Ne jamais utiliser docker compose down -v sans avoir
explicitement prévu la suppression des données.

---

### 15.13. Validation des healthchecks

Les sondes Docker de Poll et Redis sont configurées avec :

- interval : 10 secondes.
- timeout : 3 secondes.
- retries : 5.
- start_period : 5 secondes.

Redis est vérifié avec une commande PING authentifiée.

Poll est vérifié avec son endpoint /readyz.

Une première tentative de déploiement affichait Healthy
dans Compose, alors que les conteneurs ne possédaient
aucun healthcheck effectif.

Le diagnostic a été réalisé sur quatre niveaux :

1. Configuration YAML enregistrée.
2. Configuration interprétée par Compose.
3. Configuration effective des conteneurs.
4. État de santé des conteneurs.

La cause était l'absence des healthchecks dans le fichier
Compose enregistré sur le disque.

Après correction, les deux services ont été recréés.

```bash
docker compose config --quiet
docker compose up -d --force-recreate --wait --wait-timeout 90
docker compose ps -a
```

Inspection des états de santé :

```bash
for service in redis poll; do
    echo "===== $service ====="

    docker inspect "$(docker compose ps -q "$service")" \
        --format '{{json .State.Health}}' |
        python3 -m json.tool
done
```

Résultats :

| Service | État | FailingStreak | ExitCode |
|---|---|---|---|
| Redis | healthy | 0 | 0 |
| Poll | healthy | 0 | 0 |

Durées ponctuelles des sondes :

- Redis : 102,1 ms et 91,9 ms.
- Poll : 396,9 ms.

### 15.14. Test d'indisponibilité contrôlée

Date : 1er décembre 2026.

Objectif : observer le comportement de Poll lorsque
sa dépendance Redis devient indisponible.

Arrêt de Redis :

```bash
docker compose stop redis
```

Vérification des endpoints :

```bash
curl --max-time 10 -i http://127.0.0.1:8081/healthz
curl --max-time 10 -i http://127.0.0.1:8081/readyz
```

Observation des conteneurs :

```bash
watch -n 2 'docker compose ps -a'
```

Rétablissement de Redis :

```bash
docker compose start redis
```

Vérification de la récupération :

```bash
curl -i http://127.0.0.1:8081/healthz
curl -i http://127.0.0.1:8081/readyz
docker compose exec redis redis-cli LLEN votes
```

Résultats expérimentaux :

| Indicateur | Avant | Pendant | Après |
|---|---|---|---|
| Redis | healthy | arrêté | healthy |
| Poll actif | Oui | Oui | Oui |
| /healthz | 200 | 200 | 200 |
| /readyz | 200 | 503 | 200 |
| Nombre de votes | 1 | Non vérifiable | 1 |

Trois échecs consécutifs des sondes Poll ont été observés,
avec un TimeoutError Python.

Poll a retrouvé son fonctionnement normal sans
redémarrage observé de son processus.

### 15.15. Limites des expériences Poll/Redis du 1er décembre

Ces limites concernent cette première phase. Le passage du Worker à
unhealthy est ensuite observé dans le laboratoire PostgreSQL (23.8).

- La transition vers unhealthy n'a pas été observée.
- Trois échecs ont été constatés sur un seuil de cinq.
- Le test Redis correspond à un arrêt contrôlé.
- Aucune panne matérielle n'a été simulée.
- La relecture des écritures AOF incrémentales
  reste à tester.
- Le déploiement sur une machine vierge reste à valider.
- Un healthcheck ne redémarre pas automatiquement
  un conteneur.
- depends_on conditionne le démarrage mais ne garantit
  pas la disponibilité permanente des dépendances.
- La politique AOF everysec ne garantit pas une absence
  absolue de perte lors d'une panne brutale.

## 16. Tests et validation

### 16.1. Résultats actuels

| Contrôle | Statut |
|---|---|
| Construction initiale Poll | Validé |
| Construction initiale Worker | Validé |
| Construction initiale Result | Validé |
| Disponibilité des images Java | Validé |
| Présence des trois Dockerfiles | Validé |
| Présence des trois .dockerignore | Validé |
| Configuration non-root | Validé |
| Vérification des UID et GID | Validé |
| Paramètre des ports non privilégiés | Validé |
| Permissions principales | Validé |
| Métadonnées Docker | Validé |
| Reconstruction sans cache des trois images | Validé le 1er décembre ; pas un test de bout en bout |
| Démarrage des cinq services | Validé — journal 19.13–19.15 |
| Navigateur → PostgreSQL via Poll/Redis/Worker | Validé — journal 18.11 |
| Restitution de bout en bout avec Result | Validé avec polling et actualisation navigateur — journal 19.14–19.15 |
| Result : compte dédié et SELECT seul | Validé — journal 19.5 |
| Result : sondes natives, panne PostgreSQL et reprise | Validé dans les scénarios contrôlés — journal 19.2–19.3 et 19.10 |
| Worker : INSERT, UPSERT, compte dédié, readiness | Validé — journal 18.5–18.6 |
| Worker : reprises manuelles et redémarrage automatique | Validé dans les scénarios contrôlés — journal 18.7–18.9 |
| Persistance PostgreSQL après recréation contrôlée | Validé — journal 17.22 |

### 16.2. Audit des fichiers Docker

```bash
for service in poll worker result; do
    echo "===== $service / Dockerfile ====="
    cat "$service/Dockerfile"

    echo "===== $service / .dockerignore ====="
    cat "$service/.dockerignore"
    echo
done
```

Audit réalisé le 1er décembre 2026.

Les six fichiers correspondent aux choix techniques
documentés dans ce README.

### 16.3. Première validation fonctionnelle et contrôles restants

La chaîne navigateur → Poll → Redis → Worker → PostgreSQL → Result est
validée. Les contrôles cochés correspondent aux expériences consignées ;
ils ne constituent ni un test de charge ni une reprise après perte complète du serveur.

- [x] Démarrer les cinq services.
- [x] Vérifier leur état.
- [x] Vérifier les endpoints `/healthz`.
- [x] Vérifier les endpoints `/readyz`.
- [x] Accéder à l'interface Poll.
- [x] Envoyer un vote.
- [x] Vérifier sa transmission à Redis.
- [x] Vérifier son traitement par Worker.
- [x] Vérifier son enregistrement dans PostgreSQL.
- [x] Vérifier son affichage dans Result.
- [x] Vérifier la modification d'un vote existant.
- [ ] Vérifier la persistance après redémarrage.
- [ ] Vérifier le redéploiement sans cache.

### 16.4. Critères de validation finale

La première validation fonctionnelle des cinq services est achevée :
un vote Poll est consommé par Worker, enregistré puis affiché dans Result,
et un changement de choix est propagé sans nouvelle ligne pour le même votant.
Le contrôle final croise SQL, file Redis vide, navigateur et cinq états healthy.

La livraison complète reste à vérifier : reconstruction finale sans cache,
déploiement intégral sur volumes vierges, sécurité, sauvegardes durables,
procédure d’arrêt/reprise et limites fonctionnelles connues. Les builds
sans cache historiques restent des preuves datées, pas une validation finale
réexécutée après tous les ajouts Compose.

---

## 17. Diagnostic et dépannage

### 17.1. Vérifier les images disponibles

```bash
docker image ls
```

### 17.2. Examiner les couches d'une image

```bash
docker history popeye-poll:1.0
docker history popeye-worker:1.0
docker history popeye-result:1.0
```

### 17.3. Inspecter une image

Préférer des champs ciblés pour éviter les sorties contenant un environnement sensible :

```bash
docker image inspect popeye-worker:1.0 \
    --format 'User={{.Config.User}} Entry={{json .Config.Entrypoint}} Cmd={{json .Config.Cmd}}'
```

### 17.4. Vérifier les conteneurs

```bash
docker ps
docker ps -a
```

### 17.5. Consulter les logs

Pour un conteneur existant :

```bash
docker logs NOM_DU_CONTENEUR
```

Après mise en place de Docker Compose :

```bash
docker compose ps
docker compose logs
docker compose logs -f
```

### 17.6. Contrôler les modifications Git

```bash
git status --short --branch
git diff --stat
git diff --check
git ls-files --others --exclude-standard
```

Après sélection des fichiers :

```bash
git diff --cached --stat
git diff --cached --check
git diff --cached
```

### 17.7. Problèmes courants

| Problème | Vérification |
|---|---|
| Image de base introuvable | Vérifier le tag avec docker manifest inspect |
| Échec de pip | Vérifier requirements.txt et le réseau |
| Échec Maven | Vérifier pom.xml et les dépendances |
| Échec npm ci | Vérifier la cohérence du lockfile |
| Permission denied | Vérifier UID, GID et permissions |
| Connexion Redis impossible | Vérifier réseau, hôte et authentification |
| Connexion PostgreSQL impossible | Vérifier configuration et disponibilité |
| Aucun fichier Compose | Vérifier la présence de compose.yaml |
| Port déjà utilisé | Vérifier les ports occupés sur l'hôte |

### 17.8. Précautions

Ne pas supprimer les conteneurs, images ou volumes
appartenant à d'autres projets.

Éviter les commandes globales de nettoyage sans avoir
identifié précisément les ressources concernées.

La suppression d'un volume PostgreSQL peut entraîner
la perte des données persistantes.

---

## 18. Journal de développement

### 1er décembre 2026 — Initialisation

- [x] Analyse du sujet final Popeye.
- [x] Préparation de la structure du projet.
- [x] Configuration du dépôt Git.
- [x] Création de la branche develop.
- [x] Initialisation de la structure sur develop.
- [x] Création de la branche feature/dockerfiles.
- [x] Analyse des applications fournies.
- [x] Analyse des dépendances et commandes de démarrage.
- [x] Préparation du modèle de variables d'environnement.

### 1er décembre 2026 — Construction Docker

- [x] Création du Dockerfile Poll.
- [x] Construction initiale de l'image Poll.
- [x] Vérification des images Java.
- [x] Création du Dockerfile Worker multi-stage.
- [x] Construction initiale de l'image Worker.
- [x] Création du Dockerfile Result.
- [x] Construction initiale de l'image Result.
- [x] Analyse des temps de construction.
- [x] Comparaison des tailles des images.

### 1er décembre 2026 — Optimisation

- [x] Création de poll/.dockerignore.
- [x] Création de worker/.dockerignore.
- [x] Création de result/.dockerignore.
- [x] Exclusion des caches Python.
- [x] Exclusion des artefacts Maven locaux.
- [x] Exclusion des dépendances Node.js locales.
- [x] Exclusion des fichiers d'environnement locaux.

### 1er décembre 2026 — Sécurisation

- [x] Création du compte appuser pour Poll.
- [x] Création du compte appuser pour Worker.
- [x] Utilisation du compte node pour Result.
- [x] Ajout des instructions USER.
- [x] Vérification des utilisateurs non-root.
- [x] Vérification des UID et GID.
- [x] Vérification du paramètre des ports non privilégiés.
- [x] Vérification des permissions principales.
- [x] Inspection des métadonnées des trois images.
- [x] Audit des Dockerfiles et Dockerignore.

### Finalisation historique des branches précédentes

Les trois builds sans cache sont validés (journal 16.8). Les PR 1 et 2
ont été fusionnées dans `develop` avec conservation des commits :
`72b11c4`, puis `ad23c37`. Ces opérations sont historiques ; elles ne
valent pas autorisation de publier cette consolidation.

### 1er décembre 2026 — Intégration Poll et Redis

Travaux réalisés :

- Validation des trois Dockerfiles sans cache.
- Étude du fonctionnement du cache Docker.
- Validation des utilisateurs non-root.
- Fusion de la première Pull Request dans develop.
- Synchronisation de feature/compose.
- Création du fichier compose.yaml.
- Déploiement de Poll et Redis.
- Validation du réseau et du DNS Docker.
- Correction du socket de contrôle Gunicorn.
- Génération sécurisée des secrets.
- Activation de l'authentification Redis.
- Sauvegarde et restauration RDB.
- Migration vers un volume persistant.
- Activation et validation de la persistance AOF.
- Configuration des healthchecks.
- Diagnostic de la configuration effective des conteneurs.
- Test d'indisponibilité contrôlée de Redis.
- Validation de la récupération de Poll.
- Conservation du vote initial.

#### Historique Git

| Commit | Description |
|---|---|
| c0f01d5 | Construction des images applicatives sécurisées |
| 7f0aa9d | Correction du format Markdown |
| 72b11c4 | Fusion de la Pull Request 1 |
| dc8e11a | Désactivation du socket de contrôle Gunicorn |
| 96da9a3 | Orchestration de Poll et Redis persistant |

Branche de cette étape historique : `feature/compose`.
La suite PostgreSQL est documentée en section 21.



### 2 décembre 2026 — PostgreSQL puis Worker

- PostgreSQL : sauvegarde/restauration, SCRAM, ACL, initialisation automatique
  et migration principale validés ; README PostgreSQL publié historiquement
  au commit `321bfc6` après le commit technique `55ba6d9`.
- PR 3 PostgreSQL fusionnée dans develop : `7fa010a` (journal 17.51).
- `feature/worker` : audit runtime, laboratoire JVM, ajout curl et Compose,
  laboratoire isolé, INSERT/UPSERT, pannes Redis/PostgreSQL et reprise.
- Redémarrage `on-failure:5` validé pour un redémarrage automatique observé.
- Intégration principale puis validation navigateur a → c : trois lignes
  finales, file vide, quatre services healthy.
- Documentation Worker consolidée ici à partir de 17.52 et 18.1–18.11.
- À cette clôture Worker, PR et intégration Result restaient à réaliser ;
  leur suite historique est documentée ci-dessous.

### 3 décembre 2026 — Result et validation des cinq services

- Fusion Worker : PR 4, commits technique `96525d3`, documentation `96720e6`,
  merge `6feb359` ; synchronisation puis ouverture de `feature/result`.
- Audit Node.js, dépendances, entrypoint, V8 et mémoire ; choix d’une sonde native.
- Ajout technique Result : `compose.yaml`, 59 insertions sans suppression,
  sans changement du Dockerfile ni du code applicatif (journal 19.4 et 19.15).
- Réutilisation du LAB Worker, preuve Engine.IO/Socket.IO sur polling,
  INSERT/UPSERT puis panne PostgreSQL et reprise de Result/Worker.
- Arrêt du seul Result LAB pour libérer 8082, puis déploiement principal ciblé.
- Test navigateur SaltStack puis Puppet du même votant : SQL final A1/B1/C2,
  total 4, file vide, affichage actualisé et cinq services healthy (19.15).
- Documentation Result consolidée ici ; revue, publication et PR Result restent
  à préparer séparément. Aucun volume n’a été supprimé.

## 19. Feuille de route

### Phase 1 — Initialisation

- [x] Structuration du dépôt.
- [x] Configuration Git.
- [x] Mise en place du workflow de développement.

### Phase 2 — Images Docker

- [x] Dockerfile Poll.
- [x] Dockerfile Worker.
- [x] Dockerfile Result.
- [x] Configuration des fichiers .dockerignore.
- [x] Exécution non-root.
- [x] Construction sans cache.

### Phase 3 — Poll et Redis

- [x] Configuration Docker Compose.
- [x] Réseau Docker et DNS interne.
- [x] Authentification Redis.
- [x] Gestion des secrets.
- [x] Sauvegarde et restauration RDB.
- [x] Volume persistant.
- [x] Activation AOF.
- [x] Recréation des conteneurs.
- [x] Healthchecks.
- [x] Test de récupération après indisponibilité.

### Phase 4 — PostgreSQL

- [x] Image officielle PostgreSQL 18 Alpine et processus étudiés.
- [x] Schéma, volume et persistance après recréation.
- [x] Transactions, UPSERT, WAL, LSN et checkpoints étudiés.
- [x] Sauvegarde logique et restauration dans une base distincte.
- [x] SCRAM TCP, HBA et healthcheck SQL authentifié.
- [x] Comptes distincts et moindre privilège validés manuellement.
- [x] Initialisation automatique validée sur volume vierge isolé.
- [x] Migration non destructive du cluster principal.
- [ ] Sauvegarde durable externalisée et procédure de reprise complète.
- [x] Connexion depuis le véritable Worker avec compte dédié.
- [x] Connexion depuis la véritable application Result avec compte dédié.

### Phase 5 — Worker

- [x] Intégration Compose avec compte PostgreSQL dédié et Redis authentifié.
- [x] curl, healthcheck HTTP et exécution non-root.
- [x] Limites mémoire JVM/conteneur et diagnostic cgroups v2.
- [x] Laboratoire isolé avec volumes et réseau distincts.
- [x] Connexions Jedis/JDBC, INSERT, UPSERT et lectures de contrôle.
- [x] Résilience Redis/PostgreSQL et reprise dans les scénarios consignés.
- [x] Un redémarrage automatique Docker, puis attente Java et reprise.
- [x] Intégration principale et chaîne navigateur → PostgreSQL validées.
- [x] Documentation Worker consolidée jusqu’à 18.11.
- [x] Pull Request Worker 4 fusionnée dans develop (`6feb359`).

### Phase 6 — Result

- [x] Audit Node.js, dépendances, entrypoint, V8 et mémoire.
- [x] Intégration Compose avec compte PostgreSQL en lecture seule.
- [x] Publication locale 8082 et sonde HTTP native Node.js.
- [x] Limites mémoire et redémarrage on-failure:5.
- [x] Laboratoire isolé, ACL et connexion réelle contrôlées.
- [x] Handshake Engine.IO et événements Socket.IO via polling.
- [x] Pannes PostgreSQL, reprise Result et récupération Worker observées.
- [x] Intégration principale des cinq services et validation métier finale.
- [x] Documentation consolidée jusqu’à 19.15.
- [ ] Revue et publication de la phase Result / PR vers develop.
- [ ] Arrêt gracieux, fraîcheur de l’affichage et arrondis à traiter selon périmètre.

### Phase 7 — Validation finale

- [x] Première validation fonctionnelle de bout en bout (19.15).
- [ ] Audit de sécurité.
- [ ] Validation des secrets.
- [ ] Construction complète sans cache.
- [ ] Déploiement sur un environnement vierge.
- [ ] Documentation finale.
- [ ] Préparation de la soutenance.
- [ ] Fusion dans main.

---

### État consolidé de livraison

| Chantier | État |
|---|---|
| Dockerfiles | Réalisés ; Worker enrichi avec curl |
| Poll / Redis / PostgreSQL | Intégrés et validés dans les périmètres consignés |
| Worker | Intégré et techniquement validé |
| Documentation Worker | Publiée historiquement au commit 96720e6 ; connaissances conservées |
| Pull Request Worker | Fusionnée — PR 4, merge 6feb359 |
| Result | Intégré, lecture seule et première validation métier achevées |
| Documentation / PR Result | Documentation consolidée ; revue et publication à réaliser |
| Isolation réseau avancée | À effectuer ; réseau bridge partagé actuellement |
| Validation finale | Fonctionnel à cinq services ; reconstruction complète, environnement vierge et livraison encore à préparer |

## 20. Références techniques

### Docker

- [Documentation Docker](https://docs.docker.com/)
- [Référence Dockerfile](https://docs.docker.com/reference/dockerfile/)
- [Multi-stage builds](https://docs.docker.com/build/building/multi-stage/)
- [Docker Compose](https://docs.docker.com/compose/)
- [Docker build context](https://docs.docker.com/build/concepts/context/)
- [Docker Networking](https://docs.docker.com/engine/network/)
- [Docker Volumes](https://docs.docker.com/engine/storage/volumes/)

### Python

- [Python](https://docs.python.org/3/)
- [Flask](https://flask.palletsprojects.com/)
- [Gunicorn](https://docs.gunicorn.org/)

### Java

- [Apache Maven](https://maven.apache.org/)
- [Eclipse Temurin](https://adoptium.net/)

### Node.js

- [Node.js](https://nodejs.org/docs/)
- [npm](https://docs.npmjs.com/)
- [Express](https://expressjs.com/)
- [Socket.IO](https://socket.io/docs/v4/)

### Bases de données

- [Redis](https://redis.io/docs/)
- [PostgreSQL](https://www.postgresql.org/docs/)

### Gestion de versions

- [Git](https://git-scm.com/doc)
- [Conventional Commits](https://www.conventionalcommits.org/)

---

## 21. PostgreSQL — laboratoire et configuration V3

### 21.1. Sources, périmètre et état de référence

Cette section conserve l’état historique PostgreSQL de `feature/postgresql`
avec le [cahier de laboratoire Notion](https://app.notion.com/p/4287c14284a1817b9b58e3957c2354c9?pvs=204),
jusqu’à **17.48 incluse**, au 2 décembre 2026. Le
[guide Notion 0.0.6](https://app.notion.com/p/4137c14284a181a09047fa5e539926ff?pvs=204)
a été consulté avant le cahier. Les sections antérieures du journal
décrivent des états intermédiaires ; 17.48 clôt le laboratoire PostgreSQL.
Les intégrations Worker puis Result sont présentées en sections 23 et 24 ; les tableaux
ci-dessous restent des preuves datées de la phase précédente.

| Périmètre | État attesté |
|---|---|
| Compose principal | Poll, Redis, PostgreSQL healthy lors des contrôles |
| PostgreSQL | 18.7 sur Alpine 3.24.4 lors de l’inspection ; tag `18-alpine` flottant |
| Stockage | `popeye_postgres_data`, monté RW sur `/var/lib/postgresql` |
| Cluster principal | Identifiant système `7714634944212111398` conservé |
| Donnée témoin principale | `lab-persistence-001`, vote `b` |
| Comptes | Admin `popeye`, `popeye_worker`, `popeye_result`, LOGIN et SCRAM |
| Réseau | TCP avec SCRAM ; TLS désactivé ; aucun port PostgreSQL publié |
| Applications restantes à la clôture PostgreSQL | Worker et Result alors absents de Compose ; Worker et Result intégrés depuis (sections 23–24) |

Les cinq conteneurs healthy de la clôture comprennent **trois services
principaux et deux laboratoires PostgreSQL**. Ce ne sont pas les cinq
composants applicatifs de l’architecture cible. Les IP, PID, durées et LSN
rapportés sont des observations datées, jamais des valeurs à coder en dur.

### 21.2. Image officielle, entrypoint et processus

L’inspection a relevé `postgres` et `psql` 18.7, `gosu` 1.20,
Alpine 3.24.4 et le compte système `postgres` UID/GID 70.
Le compte Linux `postgres` et le rôle SQL administrateur `popeye`
sont deux identités différentes.

Le lancement officiel suit les étapes suivantes :

1. L’entrypoint prépare les répertoires et leurs permissions.
2. S’il est initialement root, il relance le traitement sous le compte
   `postgres` via `exec gosu`. Le serveur définitif ne tourne pas en root.
3. Il détecte le cluster grâce à `PG_VERSION` et vérifie les anciens montages.
4. Sur stockage vierge, `initdb` initialise le cluster et sa politique HBA.
5. Un serveur temporaire, accessible par socket Unix seulement, permet la
   création de la base et l’exécution des fichiers d’initialisation.
6. Le serveur temporaire est arrêté en mode fast avec checkpoint.
7. `exec postgres` remplace le processus d’entrée : PostgreSQL devient PID 1.

Le script officiel inspecté comptait 389 lignes. Ce nombre et son contenu
sont propres à l’image observée. La suppression des variables `POSTGRES_*`
de l’environnement final par le script ne les retire pas de la configuration
Docker consultable par un administrateur.

Processus observés : serveur principal, I/O workers, checkpointer,
background writer, walwriter, autovacuum et logical replication launcher.
Leur présence ne prouve pas qu’une réplication est configurée ou testée.
L’arrêt du launcher pendant le fast shutdown d’initialisation ne constitue
pas, seul, une panne du serveur définitif.

### 21.3. PGDATA, volumes et persistance

Avec l’image PostgreSQL 18 étudiée :

```text
Montage du volume : /var/lib/postgresql
PGDATA            : /var/lib/postgresql/18/docker
PG_VERSION        : 18
```

Le montage ne doit pas être repris aveuglément d’un exemple d’une ancienne
version utilisant `/var/lib/postgresql/data`. `PGDATA` contient les fichiers
du cluster : catalogue, relations, WAL et configuration. Son mode observé
était 0700, propriétaire `postgres`, groupe `root` lors de l’audit.

Un conteneur peut être remplacé sans recréer son volume. La preuve du
laboratoire 17.22 associe changement de l’ID du conteneur, conservation du
nom et de la date de création du volume, même identifiant système du cluster,
message `Skipping initialization` et présence du vote témoin `b`.
La recréation a atteint healthy en 6,1 s. Une première tentative sans ancien
ID capturé était non concluante et n’est pas comptée comme preuve.

Cette expérience couvre un arrêt contrôlé et une recréation sur le même
stockage local. Elle ne démontre ni résistance à une panne matérielle, ni
restauration après perte du disque. Un volume persistant n’est pas une
sauvegarde indépendante. Ne pas supprimer ce volume pour appliquer une
nouvelle configuration ou relancer des scripts d’initialisation.

### 21.4. Configuration et initialisation SQL

Le service `postgres` de la section 15.5 utilise :

- des variables obligatoires avec `${VARIABLE:?message}` pour échouer tôt ;
- le volume nommé `popeye_postgres_data` ;
- deux fichiers montés en lecture seule, ordonnés par leur nom :
  `01-schema.sql`, puis `02-init-roles.sh` ;
- une politique SCRAM TCP initialisée par
  `POSTGRES_INITDB_ARGS="--auth-host=scram-sha-256 --auth-local=trust"` ;
- une sonde SQL TCP authentifiée, sans publication de port hôte.

Schéma de [`database/schema.sql`](database/schema.sql) :

```sql
CREATE TABLE IF NOT EXISTS votes
(
  id text PRIMARY KEY,
  vote text NOT NULL
);
```

La clé primaire implique unicité, non-nullité et index B-tree sur `id`.
Le type texte de `vote` et `NOT NULL` n’imposent pas une liste de valeurs
`a` à `d` : aucune contrainte CHECK n’est déclarée dans ce fichier.
Le Worker s’appuie sur ce schéma préexistant pour effectuer :

```sql
INSERT INTO votes (id, vote) VALUES ($1, $2)
ON CONFLICT (id) DO UPDATE SET vote = EXCLUDED.vote;
```

Les paramètres ci-dessus illustrent la requête ; le code Java utilise les
paramètres JDBC `?`. L’UPSERT conserve une ligne par votant et remplace son choix.

**Initialisation et migration sont distinctes.** L’entrypoint ne rejoue pas
les fichiers sur un cluster déjà initialisé. Modifier `.env`, les paramètres
`initdb` ou un fichier monté ne modifie pas automatiquement les rôles, mots
de passe ou règles HBA d’un volume existant. `IF NOT EXISTS` ne migre pas
une table existante. Une initialisation partiellement échouée exige un audit
avant toute reprise ; le script de rôles n’est pas idempotent.

### 21.5. Transactions et propriétés ACID

| Propriété | Sens | Preuve et limite du laboratoire |
|---|---|---|
| Atomicité | Une transaction est validée ou annulée | INSERT visible dans BEGIN, puis absent après ROLLBACK |
| Cohérence | Les contraintes protègent les invariants définis | PK et NOT NULL inspectés ; pas de validation exhaustive de toutes les règles métier |
| Isolation | Les transactions contrôlent la visibilité concurrente | Niveau `read committed` relevé ; concurrence entre sessions non testée |
| Durabilité | Un COMMIT doit survivre selon les garanties de stockage | COMMIT et conservation après recréation contrôlée ; crash brutal non testé |

En 17.21 : `lab-rollback-001/a` a été annulé ;
`lab-persistence-001/a` a été validé, puis modifié par UPSERT en `b`.
Une seule ligne subsistait. Les valeurs observées étaient `fsync=on`,
`synchronous_commit=on`, `full_page_writes=on`, checksums activés.
Ces paramètres participent à la fiabilité sans constituer une sauvegarde.

Exemple pédagogique, réservé à une base de laboratoire :

```sql
BEGIN;
INSERT INTO public.votes (id, vote) VALUES ('readme-demo', 'a');
SELECT id, vote FROM public.votes WHERE id = 'readme-demo';
ROLLBACK;
SELECT count(*) FROM public.votes WHERE id = 'readme-demo';
```

Le dernier résultat attendu est zéro ; cet exemple n’a pas été exécuté
pendant la rédaction et ne remplace pas les résultats datés ci-dessus.

### 21.6. WAL, LSN, checkpoints et stockage physique

Le WAL enregistre les changements nécessaires à la récupération avant que
les pages de données correspondantes soient durablement écrites. Un LSN
est une position dans ce flux, pas un numéro de vote. La position écrite et
la position synchronisée sur disque peuvent être distinctes.

Paramètres relevés : `wal_level=replica`, segments de 16 Mio,
`checkpoint_timeout=5min`, `checkpoint_completion_target=0.9`.
Un checkpoint organise l’écriture des pages modifiées et établit un point
de reprise ; il ne remplace ni COMMIT ni sauvegarde et ne signifie pas
que tout le WAL peut être supprimé manuellement.

En 17.21, la différence de LSN `0/1C25F30` → `0/1C26000` était de
**208 octets**. Elle mesure l’activité globale entre deux observations,
pas la taille exclusive du vote. Écriture et flush finaux : `0/1C263A8`.
Segment observé : `000000010000000000000001`.

La relation `votes` était localisée à `base/16384/16385` sous PGDATA :
table principale 8192 octets, index 16 Kio, total 32 Kio. Les 8 Kio
auxiliaires n’ont pas été détaillés. Ces chemins et tailles peuvent changer.

Exemples de checkpoints consignés : initialisation principale, 953 buffers,
41 ms ; checkpoint périodique, 46 buffers, 4,743 s ; initialisation automatisée,
962 buffers, 3 SLRU, 314 fichiers, 46 ms et LSN `0/1BD56F8`.
Il s’agit de mesures ponctuelles, pas d’un benchmark.

### 21.7. Sauvegarde logique et restauration

En 17.24, `pg_dump --format=custom` via TCP authentifié et
`docker compose exec -T` a produit une archive de **1586 octets**, mode 0600,
dans un répertoire temporaire privé 0700 hors du dépôt et du volume.
L’empreinte SHA-256 a été calculée puis vérifiée. `pg_restore --list`
a confirmé un format custom 1.16-0, gzip, sept entrées de catalogue dont
la table `votes`, ses données et sa clé primaire.

En 17.25, l’archive a été restaurée dans la base distincte
`popeye_restore_lab`, créée depuis `template0`, avec
`--single-transaction --exit-on-error --verbose`. Table, types, non-nullité,
PK et ligne `lab-persistence-001/b` ont été contrôlés. Les exports CSV
ordonnés des deux bases étaient identiques par `diff` et SHA-256.

Avant la migration (17.45–17.46), une **nouvelle** archive custom d’environ
1,6 ko a été créée, son catalogue et son empreinte vérifiés. Cette dernière
archive n’a pas été restaurée une seconde fois : ne pas confondre les deux
niveaux de preuve.

Exemple de sauvegarde à lancer volontairement depuis la racine, avec les
variables déjà présentes dans le conteneur et sans afficher le secret :

```bash
(
    set -e
    umask 077
    backup_dir=$(mktemp -d "${TMPDIR:-/tmp}/popeye-pg-backup.XXXXXX")
    docker compose exec -T postgres sh -c '
        PGPASSWORD="$POSTGRES_PASSWORD" pg_dump \
          -h postgres -U "$POSTGRES_USER" -d "$POSTGRES_DB" -w -Fc
    ' > "$backup_dir/popeye.dump"
    test -s "$backup_dir/popeye.dump"
    sha256sum "$backup_dir/popeye.dump" > "$backup_dir/popeye.dump.sha256"
    sha256sum -c "$backup_dir/popeye.dump.sha256"
    docker compose exec -T postgres pg_restore --list < "$backup_dir/popeye.dump"
)
```

Une restauration doit cibler une base distincte, préalablement créée et
contrôlée vide ; ne pas utiliser `--clean` sur la base principale.
L’exemple suivant suppose cette préparation et le chemin réel de l’archive :

```bash
docker compose exec -T postgres sh -c '
    PGPASSWORD="$POSTGRES_PASSWORD" pg_restore \
      -h postgres -U "$POSTGRES_USER" -d popeye_restore_lab -w \
      --single-transaction --exit-on-error --verbose
' < /chemin/prive/popeye.dump
```

Le dump porte sur une base : il ne sauvegarde pas les rôles globaux ni
les autres bases. `pg_dumpall`, `pg_basebackup` et `pg_verifybackup` étaient
disponibles, sans expérience de sauvegarde physique attestée. Ni archivage
continu WAL, ni restauration à un instant donné, ni reprise sur un serveur
perdu n’ont été démontrés. `/tmp` sur la même machine reste temporaire et
ne protège pas contre la perte du disque. Une politique de copie externe,
rétention et restauration périodique reste à définir.

### 21.8. Authentification SCRAM et pg_hba.conf

SCRAM-SHA-256 permet de vérifier le mot de passe sans le transmettre en
clair dans le protocole d’authentification. Il ne chiffre pas tout le trafic :
les connexions observées indiquaient `SSL false` et `ssl=off`.
`password_encryption=scram-sha-256` règle le format des nouveaux mots de
passe ; la méthode HBA choisit l’authentification exigée pour une connexion.

L’audit initial a trouvé sept règles : six `trust` locales/loopback et une
règle réseau générale SCRAM. Une connexion loopback sans mot de passe était
alors acceptée : la règle générale ne corrigeait pas les règles précédentes.
**La première règle HBA correspondante s’applique, sans repli sur la suivante
après échec d’authentification.**

Le durcissement manuel a sauvegardé l’original, préparé et comparé une
candidate, remplacé seulement quatre règles TCP loopback `trust`, posé
propriétaire et mode 0600, vérifié `pg_hba_file_rules` puis rechargé avec
`pg_reload_conf()`. Aucun redémarrage de Poll/Redis n’a été observé.
Le résultat final comporte :

| Type | Méthode | État |
|---|---|---|
| Deux règles socket Unix, ordinaires et réplication | `trust` | Conservées pour l’initialisation locale |
| Quatre règles TCP loopback IPv4/IPv6, ordinaires et réplication | `scram-sha-256` | Durcies |
| Règle réseau générale TCP | `scram-sha-256` | Conservée |

Soit **7 règles, 5 SCRAM, 2 trust et zéro erreur de syntaxe**.
Les connexions ordinaires IPv4, IPv6 et DNS avec le bon secret ont réussi ;
absence et mauvais mot de passe ont été refusés. Les règles de réplication
n’ont pas été testées en réplication effective. Les sockets `trust` restent
une limite assumée : l’accès au conteneur est sensible.

`POSTGRES_HOST_AUTH_METHOD` et les arguments `initdb` rendent cette politique
reproductible sur un **nouveau** volume. Ils ne réécrivent pas le HBA d’un
cluster existant. Le test 17.35 sur volume neuf a retrouvé directement les
sept règles attendues et les refus sans mot de passe.

### 21.9. Healthcheck SQL authentifié

La sonde initiale `pg_isready` prouvait que le serveur acceptait des
connexions, pas la validité du secret ni l’exécution d’une requête.
La configuration actuelle exécute `SELECT 1` sur `127.0.0.1:5432` avec
`psql`, rôle administrateur, base ciblée, `-w`, `ON_ERROR_STOP=1` et `-Atqc`.

- `$$` laisse Compose transmettre `$` au shell du conteneur, au lieu de
  substituer le secret dans le texte de la commande de sonde.
- `PGPASSWORD` fournit le secret ; `-w` interdit une attente interactive.
- `ON_ERROR_STOP` fait échouer le contrôle sur erreur SQL.
- `>-` conserve une commande shell sur une ligne à partir du YAML lisible.
- Intervalle 10 s, timeout 3 s, retries 5, start_period 30 s.

Après déploiement (17.34) : healthy, FailingStreak 0, cinq sorties `1`
et cinq ExitCode 0 ; moyenne ponctuelle 111,3 ms. Sur le premier cluster
vierge (17.35) : cinq succès, moyenne 98,9 ms. Ces mesures ne sont pas un
benchmark. Le serveur temporaire n’écoute que sur socket, ce qui évite de
valider cette sonde TCP avant le démarrage final.

Cette sonde prouve une connexion SQL administrateur ; elle ne contrôle pas
la table, les ACL applicatives ou le parcours du vote. Le recours à un
compte de sonde dédié reste une amélioration possible, non intégrée.
Un état unhealthy ne provoque pas de redémarrage automatique par lui-même.

### 21.10. Rôles, ACL et moindre privilège

Le compte créé par `POSTGRES_USER` est un superutilisateur initial. Il doit
rester un compte d’administration, distinct des connexions applicatives.
L’exécution Linux non-root ne réduit pas les privilèges SQL de ce rôle.

| Droit effectif sur la base applicative | Admin | Worker | Result |
|---|---|---|---|
| CONNECT base | Oui | Oui | Oui |
| USAGE schéma public | Oui | Oui | Oui |
| SELECT votes | Oui | Oui | Oui |
| INSERT / UPDATE votes | Oui | Oui | Non |
| DELETE / TRUNCATE votes | Oui | Non | Non |
| CREATE dans public | Oui | Non | Non |
| CREATE TEMP | Oui | Non | Non |
| DROP votes | Oui | Non | Non |
| Attributs administratifs | Oui | Non | Non |

Les ACL sont appliquées à trois niveaux : base (`CONNECT`), schéma
(`USAGE`) et table. `PUBLIC` désigne tous les rôles, pas le schéma `public`.
Les révocations sur ces trois objets évitent que les droits hérités de
`PUBLIC`, notamment TEMP, contournent la matrice. L’admin conserve sa
capacité d’administration. Les droits de propriétaire et de superutilisateur
ne se résument pas aux GRANT affichés.

ACL finales consignées : base admin `CTc`, comptes applicatifs `c` ; schéma
propriétaire `UC`, applicatifs `U` ; table admin `arwdDxtm`, Worker `arw`,
Result `r`. Lettres utiles : `C` CREATE, `T` TEMP, `c` CONNECT, `U` USAGE,
`a` INSERT, `r` SELECT, `w` UPDATE, `d` DELETE, `D` TRUNCATE,
`x` REFERENCES, `t` TRIGGER, `m` MAINTAIN. Une ACL nulle représente les
droits par défaut, pas nécessairement une absence de droit.

La création de nouveaux objets n’est pas couverte automatiquement par ces
GRANT : aucun `ALTER DEFAULT PRIVILEGES` n’est prévu dans le script.
Les ACL des bases annexes (`postgres`, templates, restauration) n’ont pas
été durcies. Le périmètre de moindre privilège attesté est la base Popeye.

Pour l’intégration Compose, transmettre à chaque application les
noms **attendus par son code** : Worker doit recevoir `POSTGRES_USER` et
`POSTGRES_PASSWORD` alimentés par les variables Worker ; Result doit recevoir
ces mêmes noms alimentés par les variables Result. Ajouter uniquement
`POSTGRES_WORKER_USER` à Worker ne suffirait pas. Les connexions réelles des
applications étaient alors à tester ; Worker est désormais validé (23.5),
Result est désormais intégré et connecté avec son rôle propre (24.5).

### 21.11. Script Bash d’initialisation automatique

[`database/init-roles.sh`](database/init-roles.sh) utilise Bash et
`set -Eeuo pipefail`. Le script inspecté mesure 2808 octets, mode 0755.
Son déroulement est le suivant :

1. Exiger les variables admin/base et les quatre variables applicatives.
2. Imposer les identités `popeye_worker` et `popeye_result`, distinctes de l’admin.
3. Créer les deux rôles en NOLOGIN, sans superuser, createdb, createrole,
   replication ni bypassrls.
4. Dans une transaction, révoquer PUBLIC puis attribuer la matrice de droits.
5. Affecter séparément les mots de passe via `psql` et `\password`, alimenté
   sur stdin, sans écrire les valeurs dans du SQL versionné.
6. Activer LOGIN pour les deux comptes dans une dernière transaction.

Le nom de base est passé comme variable psql et cité en identifiant avec
`:"db_name"`. Les noms de rôles sont fixes et contrôlés. Les sessions psql
utilisent `--no-psqlrc`, `--no-password` et `ON_ERROR_STOP=1`.

Les opérations **ne sont pas globalement atomiques** : la transaction des
ACL est déjà validée avant les changements de mots de passe et LOGIN.
Un échec ultérieur peut laisser un état partiel. Le script est **non
idempotent** (`CREATE ROLE` sans gestion de rôle existant). Il est conçu
pour un cluster vierge ; ne pas le relancer sur le principal désormais migré.
Il ne vérifie pas lui-même la force ou la différence des secrets : les audits
séparés ont confirmé trois secrets PostgreSQL distincts, sans les publier.

La syntaxe a été validée localement et dans `postgres:18-alpine`, via
conteneur temporaire sans réseau et montage RO, avant le test SQL automatique.
Le montage `02-init-roles.sh` impose son exécution après `01-schema.sql`.
Les secrets restent accessibles aux administrateurs Docker ; ne pas activer
une trace shell ou publier une inspection complète de l’environnement.

### 21.12. Laboratoires : preuves et limites

| Journal | Expérience | Résultat consigné |
|---|---|---|
| 17.19–17.20 | Image, processus, schéma et premier démarrage | Serveur PID 1 UID/GID 70 ; table vide ; TCP distant SCRAM, loopback encore trust |
| 17.21 | ROLLBACK, COMMIT, UPSERT, WAL | Annulation effective, vote témoin passé de a à b, une ligne |
| 17.22 | Recréation principale | Conteneur changé, volume/cluster et vote conservés ; six critères validés |
| 17.24–17.25 | Dump et restauration distincte | Archive contrôlée, schéma et CSV identiques |
| 17.31 | Durcissement HBA | Cinq tests TCP conformes ; 7 règles sans erreur |
| 17.34 | Sonde SQL déployée | Cinq succès, cluster et vote conservés |
| 17.35 | Premier volume vierge isolé | Healthy en 5,7 s ; HBA reproductible, schéma vide, refus sans secret |
| 17.37 | Matrice de droits manuelle | 27/27 contrôles effectifs conformes ; rôles encore NOLOGIN |
| 17.38 | SQL sous SET ROLE | Checklist 22/22 ; Worker écrit, Result lit, opérations interdites refusées |
| 17.40 | LOGIN et TCP applicatifs manuels | Checklist 8/8 ; identités indépendantes, SCRAM, superuser off, secret croisé refusé |
| 17.41–17.42 | Script et Compose | Syntaxe Bash et configuration statique validées avant exécution |
| 17.43 | Nouveau cluster automatique | Healthy en 5,7 s ; schéma puis rôles ; 9/9 contrôles de déploiement |
| 17.44 | Audit du cluster automatique | 7/7 étapes, 30/30 privilèges ; Worker INSERT/UPSERT c, Result agrège c=1, UPDATE refusé |
| 17.45–17.46 | Préparation migration | Audit, nouvelle archive, empreinte et syntaxe vérifiés |
| 17.47 | Recréation principale ciblée | Healthy en 7,0 s ; même cluster, mêmes données ; 7/7 contrôles intermédiaires |
| 17.48 | Migration des rôles et contrôles finaux | 8/8 étapes H–O ; comptes, ACL, authentification et données conformes |

Les compteurs ci-dessus correspondent à des checklists de laboratoire aux
périmètres différents, pas à une suite unitaire commune. Ils ne doivent pas
être additionnés en un score de couverture. Les applications n’offrent pas
de suite de tests automatisés attestée : `mvn test` ne démontre pas le parcours
métier et `npm test` de Result signale qu’aucun test n’est défini.

En 17.38, les refus Worker couvraient DELETE, TRUNCATE, CREATE public,
DROP votes, CREATE TEMP (5/5). Result refusait aussi INSERT et UPDATE
(7/7). Les essais négatifs étaient encadrés par BEGIN/ROLLBACK. L’UPDATE
Worker était testé via UPSERT ; l’UPSERT Result n’a pas été testé directement.
`SET ROLE` vérifie les droits mais ne prouve pas une connexion autonome :
c’est pourquoi des tests TCP distincts ont ensuite été effectués.

Pour les laboratoires isolés, un projet Compose distinct **et un override
des noms explicites des deux volumes** ont été utilisés. Changer seulement
`-p` ne suffit pas avec `name: popeye_postgres_data`. PostgreSQL seul était
démarré. Aucun volume existant n’a été supprimé.

| Cluster | Identifiant système | Donnée vérifiée en 17.44 |
|---|---|---|
| Principal | `7714634944212111398` | `lab-persistence-001/b` |
| Manuel | `7714664058221322279` | `lab-role-worker-001/b` |
| Automatique | `7714698809963536423` | `lab-auto-001/c` |

Les avertissements Alpine relatifs aux locales et l’arrêt du launcher de
réplication pendant l’initialisation n’ont pas empêché les validations SQL.
Les paramètres observés étaient UTF8, locale `en_US.utf8`, fournisseur libc,
UTC, checksums actifs, `max_connections=100`, `shared_buffers=128MB`.
En PostgreSQL 18 inspecté, `SHOW lc_collate` et `SHOW lc_ctype` ont échoué ;
les valeurs ont été vérifiées dans `pg_database`.

### 21.13. Migration non destructive du cluster principal

La migration de 17.45 à 17.48 a procédé par étapes contrôlées :

1. Vérifier que les rôles applicatifs sont absents, inventorier les cinq
   bases, identifier volume, cluster et vote historique.
2. Créer une sauvegarde logique récente, contrôler son catalogue et son SHA-256.
3. Vérifier syntaxe du script et configuration Compose.
4. Après l’accord donné pendant le laboratoire, recréer seulement `postgres`
   avec le même volume et les deux montages RO. L’entrypoint ignore
   l’initialisation du cluster existant ; les rôles ne sont pas encore créés.
5. Exécuter le script **une fois**, dans une connexion administrateur TCP
   authentifiée, puis contrôler les trois comptes LOGIN/SCRAM et les ACL.
6. Tester Worker et Result en connexions TCP indépendantes, puis comparer
   données et identifiant système avec l’état avant migration.

En 17.48, Worker a effectué INSERT/UPSERT vers `d`, puis **ROLLBACK** : zéro
ligne d’essai conservée. Result a lu `b=1`, son UPDATE a été refusé (code 3).
Le mot de passe Result utilisé pour Worker a été refusé (code 2). Les deux
sessions avaient `superuser off`, mot de passe utilisé et `SSL false`.
Le seul vote principal restait `lab-persistence-001/b` et l’identifiant
système du cluster était inchangé. Poll et Redis restaient healthy.

Cette migration concerne les rôles et privilèges du cluster existant, pas
un changement de version majeure PostgreSQL. Aucun nettoyage des données,
volumes ou laboratoires n’a été effectué. La ligne fictive principale est conservée dans les observations Worker ;
un éventuel nettoyage reste une opération ciblée à décider séparément.

### 21.14. Diagnostic sans exposition des secrets

Depuis la racine, ces commandes inspectent les objets ciblés sans afficher
l’environnement complet. Les requêtes d’administration utilisent le socket
local `trust` conservé ; elles ne prouvent donc pas l’authentification TCP.

```bash
docker compose config --quiet
docker compose ps -a
docker compose logs --tail=80 postgres
docker inspect "$(docker compose ps -q postgres)" --format '{{json .Mounts}}'
docker inspect "$(docker compose ps -q postgres)" --format '{{json .State.Health}}'
docker compose exec -T postgres sh -c '
    psql -X -w -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 <<SQL
SHOW data_directory;
SHOW hba_file;
SHOW password_encryption;
SHOW ssl;
SHOW fsync;
SHOW synchronous_commit;
SHOW wal_level;
SHOW wal_segment_size;
SHOW checkpoint_timeout;
SHOW checkpoint_completion_target;
SHOW full_page_writes;
SELECT system_identifier FROM pg_control_system();
SELECT datname, datcollate, datctype, datlocprovider FROM pg_database;
SELECT rule_number, type, database, user_name, address, auth_method, error
FROM pg_hba_file_rules ORDER BY rule_number;
SELECT rolname, rolcanlogin, rolsuper, rolcreatedb, rolcreaterole,
       rolreplication, rolbypassrls
FROM pg_roles WHERE rolname IN ('"'"'popeye'"'"', '"'"'popeye_worker'"'"', '"'"'popeye_result'"'"');
SELECT pg_current_wal_lsn(), pg_current_wal_flush_lsn();
SELECT pg_relation_filepath('"'"'public.votes'"'"'),
       pg_relation_size('"'"'public.votes'"'"'),
       pg_indexes_size('"'"'public.votes'"'"'),
       pg_total_relation_size('"'"'public.votes'"'"');
SQL
'
```

Pour contrôler réellement une connexion Worker TCP avec les variables du
service PostgreSQL, sans modifier la base :

```bash
docker compose exec -T postgres sh -c '
    PGPASSWORD="$POSTGRES_WORKER_PASSWORD" psql -X -w \
      -h postgres -U "$POSTGRES_WORKER_USER" -d "$POSTGRES_DB" \
      -v ON_ERROR_STOP=1 -c "SELECT session_user, current_user, count(*) FROM public.votes;"
'
```

Dans une session psql d’administration, `\du`, `\l+`, `\dn+ public`,
`\dp public.votes` et `\d+ public.votes` complètent le diagnostic.
Pour les ACL effectives, utiliser `has_database_privilege`,
`has_schema_privilege` et `has_table_privilege` en précisant le rôle testé.
Ne pas publier `pg_authid.rolpassword`, les vérificateurs SCRAM ou `.env`.
Éviter le rendu intégral de `docker compose config` et de `docker inspect`,
qui peut exposer les secrets interpolés ; préférer les champs ciblés.

| Symptôme | Vérification utile |
|---|---|
| Modification initdb sans effet | Le volume contient-il déjà `PG_VERSION` ? |
| Mot de passe refusé | Identité, base, secret local et première règle HBA correspondante |
| Connexion sans secret acceptée | Socket Unix ou règle TCP `trust` résiduelle ? |
| `permission denied for table/schema/database` | CONNECT, USAGE, puis droits de table et héritage PUBLIC |
| `role already exists` dans le script | Script relancé sur cluster déjà configuré ; auditer l’état partiel |
| Healthy mais vote absent | Sonde SELECT 1 distincte du schéma et du parcours Worker |
| Données de laboratoire inattendues | Vérifier les noms réels des volumes, pas seulement le nom du projet |
| Locale Alpine absente | Lire les logs et vérifier les attributs réels dans pg_database |

### 21.15. Limites et prochaines intégrations

- Worker et Result sont désormais intégrés avec comptes dédiés et sondes
  (sections 23–24) ; conserver ces séparations lors des prochaines évolutions.
- Première validation navigateur → Result et modification du vote achevée
  (19.15) ; élargir les essais de reprise et de déploiement final.
- Worker et Result sont désormais connectés depuis leurs vrais conteneurs
  avec leurs rôles propres. Les premières validations SQL
  utilisaient notamment psql depuis le conteneur PostgreSQL.
- Définir une sauvegarde durable hors machine et une procédure de reprise
  complète ; conserver les archives existantes en attendant.
- Évaluer TLS, les sockets trust, le compte de sonde administrateur, les ACL
  des autres bases et les droits des futurs objets selon le périmètre retenu.
- Tester les scénarios non couverts : crash brutal, concurrence, relecture
  AOF incrémentale, réplication et déploiement intégral vierge.
- Prévoir une stratégie de migration versionnée plutôt que rejouer le script
  de création de rôles ; traiter explicitement les échecs partiels.
- Décider du nettoyage ciblé des lignes fictives et des laboratoires ; aucun
  nettoyage global ou `down -v` n’est nécessaire à cette documentation.

### 21.16. Références de vérification PostgreSQL

- Fichiers locaux : [`compose.yaml`](compose.yaml),
  [`schema.sql`](database/schema.sql), [`init-roles.sh`](database/init-roles.sh),
  [`.env.example`](.env.example), [`Worker.java`](worker/src/main/java/worker/Worker.java),
  [`server.js`](result/server.js).
- [Image officielle PostgreSQL](https://hub.docker.com/_/postgres) et
  [sources docker-library/postgres](https://github.com/docker-library/postgres).
- [Documentation PostgreSQL 18](https://www.postgresql.org/docs/18/),
  [WAL](https://www.postgresql.org/docs/18/wal-intro.html),
  [pg_hba.conf](https://www.postgresql.org/docs/18/auth-pg-hba-conf.html),
  [privilèges](https://www.postgresql.org/docs/18/ddl-priv.html),
  [pg_dump](https://www.postgresql.org/docs/18/app-pgdump.html),
  [pg_restore](https://www.postgresql.org/docs/18/app-pgrestore.html).

Ces liens permettent de poursuivre la vérification ; les résultats propres
au projet proviennent du cahier et des fichiers, pas d’une supposition à
partir de la documentation générale.

## 22. Préparation de la soutenance

Points à savoir expliquer et démontrer dans le périmètre déjà validé :

1. Distinguer image, conteneur, couche, cache, contexte et volume ; expliquer
   `--no-cache` et `--pull`, `.gitignore` et `.dockerignore`, `EXPOSE` et publication.
2. Justifier le multi-stage Java, le lockfile Node, les utilisateurs non-root
   et la propriété root des fichiers ; distinguer privilèges Linux et SQL.
3. Décrire le chemin du vote et identifier les liens déjà testés et ceux
   désormais validés jusqu’à Result et distinguer la livraison globale restante.
4. Expliquer DNS de service, IP dynamiques, réseau bridge et absence de
   publication des ports Redis/PostgreSQL ; bridge ne signifie pas réseau internal.
5. Comparer RDB, AOF everysec et WAL PostgreSQL, leurs finalités et limites.
6. Expliquer l’entrypoint officiel, gosu, PID 1, serveur temporaire, PGDATA 18,
   scripts initdb et différence entre initialisation et migration.
7. Montrer la table votes et justifier PK, NOT NULL, transaction et UPSERT.
8. Relier ACID aux expériences réellement effectuées, sans prétendre avoir
   testé concurrence ou panne brutale ; interpréter LSN et checkpoint.
9. Distinguer persistance, sauvegarde et restauration ; expliquer le dump
   custom, l’intégrité SHA-256, la comparaison CSV et les limites de `/tmp`.
10. Expliquer première règle HBA, socket/TCP, SCRAM/TLS et mot de passe utilisé ;
    justifier les deux règles trust restantes et leurs limites.
11. Lire les ACL, distinguer PUBLIC de public, expliquer CONNECT/USAGE/droits
    de table et prouver le refus d’écriture de Result.
12. Décrire les phases du script, NOLOGIN avant secret, limites d’atomicité,
    non-idempotence et procédure unique de migration du principal.
13. Distinguer liveness, readiness et healthcheck SQL ; expliquer pourquoi
    healthy ne valide ni la chaîne métier ni une récupération automatique.
14. Préparer une démonstration avec requêtes de lecture et résultats datés,
    en masquant les secrets, puis une liste explicite des intégrations restantes.

### 22.1. Questions Worker et réponses pour la soutenance

Ces réponses complètent les quatorze points précédents ; les détails des
expériences et leurs limites figurent en section 23.

1. **Pourquoi un Dockerfile multi-stage Java ?** Le builder possède JDK et
   Maven pour compiler et assembler. Le runtime repart d’un JRE et reçoit
   seulement le JAR : moins d’outils inutiles, de caches et de composants à
   maintenir dans l’image exécutée, tout en construisant depuis les sources.

2. **Quelle différence entre JDK et JRE ?** Le JDK fournit les outils de
   développement dont javac ; le JRE fournit l’environnement pour exécuter
   le bytecode avec la JVM. Le Worker n’a pas besoin de recompiler ses
   sources à chaque démarrage, d’où le JRE dans le second stage.

3. **Quel est le rôle de Maven ?** Il utilise le pom.xml pour résoudre les
   dépendances et piloter le cycle de construction. Ici compiler 3.16.0
   cible Java 25 et assembly 3.8.0 produit le JAR avec dépendances pendant
   package. Maven est un outil de build, pas le serveur métier du Worker.

4. **Pourquoi un JAR avec dépendances ?** Il embarque classes applicatives
   et bibliothèques nécessaires, avec une classe principale dans le manifeste.
   Le lancement `java -jar worker.jar` ne nécessite ni Maven ni téléchargement
   des bibliothèques à chaque démarrage. La JVM reste indispensable.

5. **Pourquoi curl dans le runtime ?** Le JRE audité n’en disposait pas.
   curl vérifie le véritable endpoint HTTP readiness depuis le conteneur et
   traduit un échec HTTP en code de sortie grâce à --fail. Son installation
   minimale est justifiée par cette sonde, avec nettoyage des index APT.

6. **Pourquoi appuser non-root ?** Le processus de traitement n’a besoin ni
   d’installer des paquets ni de modifier le JAR. UID/GID 10001 et fichier
   root:root 0644 permettent la lecture sans écriture ordinaire. Cela limite
   les permissions Linux sans remplacer les restrictions du compte SQL.

7. **ENTRYPOINT et CMD ?** L’entrypoint Temurin prépare éventuellement les
   certificats puis exécute par exec les arguments du CMD. Le CMD définit
   `java -jar worker.jar` en forme exec. Java devient PID 1 ; la présence du
   script de certificats n’active pas automatiquement TLS dans les clients.

8. **Pourquoi aucun port Worker publié ?** Son activité métier est cliente
   de Redis et PostgreSQL. Son serveur HTTP interne est interrogé par curl
   dans le même conteneur ; aucun accès navigateur direct n’est nécessaire.
   EXPOSE 80 décrit ce port sans le publier sur l’hôte.

9. **Comment les noms de services sont-ils résolus ?** Le réseau Compose
   fournit la résolution DNS interne pour redis et postgres. Les applications
   utilisent ces noms stables et les ports internes, indépendamment des IP
   attribuées lors de chaque création de conteneur.

10. **Jedis et JDBC ?** Jedis est le client Redis, avec AUTH, PING et BLPOP.
    JDBC est l’interface Java d’accès SQL, utilisée ici avec le pilote
    PostgreSQL pour ouvrir une connexion et exécuter un PreparedStatement.
    Ces échanges utilisent deux services et deux connexions distincts.

11. **Comment fonctionne BLPOP ?** Il retire le premier élément à gauche
    d’une liste, ou attend qu’un élément existe. Avec timeout zéro, l’attente
    n’expire pas d’elle-même. Le message est retiré avant l’écriture SQL :
    BLPOP n’est pas un système d’accusé de réception après COMMIT.

12. **Pourquoi éviter un polling permanent ?** Une connexion bloquée attend
    côté Redis au lieu d’enchaîner des requêtes vides et des temporisations
    côté client. Le laboratoire a observé flags=b, cmd=blpop et un client
    bloqué. Cela ne remplace pas un benchmark comparatif de performances.

13. **Comment une requête préparée protège-t-elle le SQL ?** Le code passe
    les valeurs aux paramètres ? via setString, séparément de la syntaxe
    SQL. Ces valeurs ne deviennent pas du code SQL concaténé. Il faut
    néanmoins valider le JSON et les contraintes métier indépendamment.

14. **Comment fonctionne l’UPSERT ?** Sans conflit de clé primaire, INSERT
    crée la ligne. Si id existe, ON CONFLICT applique UPDATE avec EXCLUDED.vote,
    la nouvelle valeur proposée. Le même votant peut changer son choix
    sans créer une deuxième ligne, comme dans les tests synthétique et navigateur.

15. **Pourquoi un rôle PostgreSQL dédié ?** popeye_worker ne reçoit que
    CONNECT, USAGE et SELECT/INSERT/UPDATE sur votes. Les opérations inutiles
    et privilèges administratifs restent refusés. Une erreur applicative
    n’a donc pas les mêmes capacités qu’une session superutilisateur.

16. **Heap et mémoire totale ?** Le heap contient les objets Java. Le processus
    utilise aussi stacks de threads, metaspace, code JIT, buffers et mémoire
    native. La mémoire comptabilisée pour le conteneur inclut encore d’autres
    coûts ; limiter Xmx ne borne pas à lui seul toute cette consommation.

17. **Pourquoi heap 128 Mio et conteneur 256 Mio ?** Le heap initial de
    32 Mio et maximum de 128 Mio encadrent les objets Java. Les 256 Mio
    laissent une marge pour le hors heap et les sondes sur notre hôte de
    8 Go. Cette répartition reste provisoire sans essai de charge intensif.

18. **Quel rôle pour les cgroups ?** Le noyau comptabilise et limite les
    ressources du groupe de processus du conteneur. memory.max expose la
    limite, memory.current la consommation et memory.events les événements.
    UseContainerSupport permet à la JVM de tenir compte des limites détectées.

19. **Qu’est-ce qu’un OOM Kill ?** Le noyau tue un processus lorsqu’une
    pression mémoire ne peut plus être résolue, notamment sous limite cgroup.
    Ce mécanisme est différent d’une OutOfMemoryError gérée ou affichée par
    Java. Vérifier OOMKilled et les compteurs ; aucun OOM Kill n’a été observé ici.

20. **Liveness et readiness ?** healthz indique que le serveur HTTP répond.
    readyz vérifie Redis et la connexion PostgreSQL. Pendant la panne SQL,
    Worker était vivant (200) mais non prêt (503), car son thread HTTP
    continuait alors que l’écriture métier était impossible.

21. **Pourquoi unhealthy ne redémarre-t-il pas forcément ?** Le healthcheck
    met à jour un état de santé sans terminer le processus. La politique
    on-failure attend une sortie en erreur. Le laboratoire a observé un
    Worker running/unhealthy jusqu’à l’injection d’un message provoquant sa sortie.

22. **depends_on, healthcheck, restart ?** depends_on impose les conditions
    initiales pilotées par Compose ; healthcheck mesure périodiquement la
    disponibilité ; restart reprend après la terminaison du processus selon
    sa politique. Leur combinaison ne remplace pas une logique de reprise applicative.

23. **Que se passe-t-il si Redis s’arrête ?** Dans le scénario observé,
    BLPOP rencontre une rupture Jedis, l’exception remonte et Worker quitte
    avec code 1. Sans restart, une relance manuelle est requise. Avec
    on-failure:5, Docker a relancé Java, qui a attendu Redis puis repris.

24. **Que se passe-t-il si PostgreSQL s’arrête ?** Le serveur HTTP peut
    rester actif, avec readyz 503. Au message suivant, prepareStatement a
    échoué sur connexion fermée ; Worker a tenté la remise en file puis
    quitté avec code 1. Après reprise, le message a été traité dans le LAB.

25. **Comment le message est-il remis en file ?** Le code conserve le JSON
    retiré et, dans la capture SQLException autour d’updateVote, appelle
    redisConn.lpush("votes", voteJSON). Cette remise en tête a été constatée
    par LLEN=1 et contrôle du message synthétique avant relance.

26. **Pourquoi la récupération n’est-elle pas toujours garantie ?** Un crash
    avant la capture, un JSON invalide ou un Redis indisponible pendant
    LPUSH peuvent empêcher la récupération. Le code est best effort ; le
    succès du scénario contrôlé ne supprime pas ces fenêtres de perte.

27. **Pourquoi on-failure:5 ?** Cette politique reprend après une sortie
    non nulle tout en définissant un plafond de tentatives Docker. Elle
    convient à l’erreur fatale observée et laisse visible un échec répété.
    Un redémarrage a été validé ; l’épuisement du plafond n’a pas été testé.

28. **Retries Docker et Java ?** Docker relance le processus après son
    arrêt. Java peut ensuite rester vivant dans sa boucle d’attente des
    connexions avec pause d’une seconde pour les exceptions prises en charge.
    Cinq tentatives Docker ne signifient donc pas cinq tentatives de connexion Java.

29. **Comment les laboratoires sont-ils isolés ?** Projet, réseau et noms
    physiques des deux volumes sont distincts, via override Compose. Le
    nom de projet seul ne suffit pas lorsque name fixe les volumes. Les
    montages, cluster SQL, file vide et absence d’effet sur le principal ont été vérifiés.

30. **Comment prouver persistance et intégrité ?** Comparer les données et
    l’identité du cluster avant/après, vérifier le changement d’ID du conteneur
    et la conservation du volume. Pour une sauvegarde, vérifier empreinte,
    restauration distincte, schéma et exports ; une simple sonde healthy ne suffit pas.

31. **Comment prouver le traitement complet du vote ?** Croiser POST
    navigateur, traitement Worker, file finale et agrégation SQL. Le test
    a puis c du même nouvel identifiant a produit une troisième ligne puis
    sa modification, sans doublon. La restitution Result reste hors de cette preuve.

32. **Pourquoi pas exactly-once ?** Redis et SQL ne participent pas à une
    transaction atomique commune : le retrait précède l’écriture, avec des
    résultats incertains possibles en cas de panne. L’UPSERT garantit une
    unicité de ligne par id, pas une exécution unique de chaque événement.

33. **Quelles améliorations de production ?** Étudier Streams/Consumer Groups,
    ACK, reprise des messages en traitement, DLQ, backoff, ordre/idempotence
    des événements et métriques. Ces pistes demanderaient des changements
    et tests dédiés ; elles ne sont pas implémentées dans le Worker fourni.

34. **Pourquoi les mesures ne sont-elles pas un benchmark ?** Elles sont
    des instantanés de petits scénarios sur l’hôte de travail, sans protocole
    de charge contrôlé ni mesure répétée de débit, latence et saturation.
    Elles décrivent l’environnement observé sans prouver une capacité en production.

### 22.2. Questions Result et validation des cinq services

Ces questions complètent les chapitres précédents sans remplacer les
questions Docker, PostgreSQL ou Worker.

1. **Quel est le rôle de Result ?** Il lit PostgreSQL avec un compte dédié,
   agrège les votes et les diffuse aux navigateurs. Il ne consomme pas Redis
   et n’écrit pas les votes ; Worker reste le composant d’écriture. L’absence
   de nouveaux messages n’empêche pas Result de lire les données déjà persistées.

2. **Node.js, V8 et libuv ?** Node.js fournit le runtime et ses API, V8 exécute
   JavaScript et gère les objets du heap, libuv contribue à la boucle
   d’événements et aux I/O asynchrones. Le code JavaScript principal traite
   ses callbacks dans la boucle ; une longue opération synchrone peut la bloquer.

3. **Pourquoi npm ci --omit=dev ?** npm ci installe conformément au lockfile
   et échoue si les manifestes ne sont pas cohérents ; --omit=dev évite les
   dépendances de développement installées. Copier les manifestes avant
   le code rend cette étape réutilisable en cache lorsque seul le code change.

4. **Pourquoi aucun curl dans Result ?** Le runtime Node.js audité fournit
   fetch et AbortSignal.timeout. La sonde native vérifie le véritable
   endpoint HTTP sans installer un client supplémentaire. Le comportement
   positif 200 et négatif réseau/503 a été testé avant l’application réelle.

5. **Que vérifie response.ok ?** fetch peut résoudre sa promesse avec une
   réponse 503. response.ok n’est vrai que pour un statut HTTP 2xx ; la sonde
   quitte alors en 0, sinon en 1. Le catch couvre notamment les erreurs
   réseau et l’annulation par délai, distinctes d’un simple statut HTTP reçu.

6. **Pourquoi old-space 128 Mio et conteneur 256 Mio ?** L’option borne
   l’ancienne génération V8, pas tout le heap ni les allocations natives.
   Le heap limit total observé était 131 Mio. La limite cgroup de 256 Mio
   conserve une marge pour le reste, à confirmer en charge et avec les sondes.

7. **Heap et RSS sont-ils comparables ?** Le heap contient les objets gérés
   par V8 ; RSS mesure les pages résidentes du processus, y compris d’autres
   composants. Un maximum de heap n’est pas une consommation effective.
   La mémoire cgroup comporte encore un autre périmètre de comptabilisation.

8. **Comment Result peut-il lire sans écrire ?** CONNECT autorise la base,
   USAGE le schéma et SELECT la table. Les droits effectifs d’écriture ont
   été contrôlés faux par has_table_privilege, et la session réelle a été
   identifiée en popeye_result. L’administrateur et Worker restent séparés.

9. **Pourquoi Result attend-il seulement PostgreSQL ?** Sa fonction immédiate
   dépend de la lecture SQL, pas d’un accès direct à Redis ou Worker.
   depends_on conditionne le démarrage piloté par Compose ; il ne rend pas
   les autres composants continuellement disponibles après ce démarrage.

10. **Comment les scores sont-ils calculés ?** GROUP BY vote rassemble les
    lignes par option, COUNT(id) les compte car id est non nul. Le serveur
    complète les options absentes par zéro puis émet une chaîne JSON dans
    scores. Le navigateur parse cette chaîne et met à jour son affichage.

11. **HTTP, WebSocket et Socket.IO sont-ils équivalents ?** Non : Socket.IO
    fournit des événements au-dessus d’Engine.IO, lequel gère session et
    transport. HTTP long polling ou WebSocket peuvent transporter les paquets.
    Ici le frontend force polling ; le handshake propose WebSocket sans
    démontrer un upgrade effectif.

12. **Quelle preuve protocolaire possédons-nous ?** Handshake Engine.IO v4
    en polling, connexion au namespace, message Welcome! et quatre scores
    A2/B2/C2/D2. Les scores bruts après les mutations à neuf/dix votes ne
    sont pas fournis. La preuve navigateur finale complète le volet métier,
    sans inventer une capture brute absente.

13. **Pourquoi les 25 % initiaux ne suffisaient-ils pas ?** Le frontend
    initialise lui-même ses pourcentages à 25 %. Un affichage équilibré seul
    pourrait donc être un état par défaut. Les événements reçus, les totaux
    et les changements asymétriques ont permis de vérifier des données réelles.

14. **Que s’est-il passé pendant la panne PostgreSQL ?** Result a redémarré
    une fois puis est resté vivant dans les retries initiaux, avec healthz
    200 et readyz 503. Après retour de la base, il s’est reconnecté et est
    redevenu healthy sans relance manuelle ; l’erreur fatale initiale exacte
    n’avait pas été capturée.

15. **Pourquoi Worker est-il resté non prêt après le retour SQL ?** Sa
    connexion métier précédente était invalide et son attente Redis ne la
    remplaçait pas. Une injection contrôlée a déclenché l’erreur SQL, puis
    la reprise automatique et le retraitement. La remise en file est cohérente
    avec le code et les logs ; son état intermédiaire n’a pas été capturé ici.

16. **Quel défaut de pourcentage a été constaté ?** A/B/C sont arrondis,
    puis D est calculé par différence à 100. Trois votes A1/B1/C1 produisent
    D1 % sans vote D. C’est un artefact du frontend, pas une ligne SQL
    supplémentaire, et aucun correctif de code n’a été réalisé ici.

17. **Comment démontrer le bout en bout ?** Corréler deux votes d puis c du
    même votant, les traitements Worker, SQL final A1/B1/C2, file vide et
    affichage automatique A25/B25/C50/D0. Les cinq services healthy et les
    sondes complètent la preuve, sans être suffisants à eux seuls.

18. **Un code 137 prouve-t-il un OOM ?** Non. Result LAB avait OOMKilled
    false ; un SIGKILL après délai d’arrêt est probable, mais non démontré.
    L’arrêt gracieux reste à investiguer. Il faut croiser code, événements
    mémoire et historique des signaux plutôt qu’attribuer une cause unique.

19. **Pourquoi la livraison globale n’est-elle pas terminée ?** Le succès
    métier à cinq services ne valide pas toute la charge, les pannes brutales,
    le déploiement complet vierge, les sauvegardes externes, la sécurité ou
    l’arrêt gracieux. La reconstruction finale sans cache et la revue restent à faire.

20. **Pourquoi une page visible ne prouve-t-elle pas la fraîcheur des données ?**
    Pendant la panne, les anciens scores pouvaient rester affichés sans
    indicateur visible de déconnexion. Il faut vérifier état de connexion,
    sondes, données SQL et réception de nouveaux scores pour conclure à une
    information à jour. Ajouter un indicateur serait une amélioration future.

## 23. Worker Java — intégration, sécurité et résilience

### 23.1. Sources, technologies et rôle

La phase Worker s’appuie sur le README précédent conservé ci-dessus,
[`worker/Dockerfile`](worker/Dockerfile), [`worker/pom.xml`](worker/pom.xml),
[`Worker.java`](worker/src/main/java/worker/Worker.java), [`compose.yaml`](compose.yaml),
les résultats fournis et le [cahier Notion](https://app.notion.com/p/4287c14284a1817b9b58e3957c2354c9?pvs=204),
sections **17.52 et 18.1 à 18.11**, du 2 décembre 2026.
Les résultats sont ceux des expériences consignées, sans nouvelle exécution
ni nouveau test de panne pendant cette mise à jour documentaire.
Le texte de demande joint s’interrompt à la ligne « Isolation réseau avanc » ;
la suite de la roadmap est fondée sur les limites connues et Notion.

Worker relie la file Redis à PostgreSQL. Il n’affiche pas les résultats :
il consomme les messages JSON et écrit les votes avec une requête préparée.
La chaîne validée est **Navigateur → Poll → Redis → Worker → PostgreSQL**.
À cette clôture Worker, Result Node.js restait à intégrer. Cette étape
est désormais validée dans la phase suivante (section 24).

| Technologie | Version ou observation | Fonction |
|---|---|---|
| Java | Eclipse Temurin 25.0.5.1 observé | Exécution du bytecode dans la JVM |
| Maven | Image `maven:3.9-eclipse-temurin-25` | Construction dans le builder |
| Jedis | 8.0.1 | Client Redis Java |
| PostgreSQL JDBC | 42.7.13 | Pilote SQL Java/PostgreSQL |
| org.json | 20260814 | Lecture des champs JSON |
| Maven Compiler Plugin | 3.16.0, release 25 | Compilation Java |
| Maven Assembly Plugin | 3.8.0 | Assemblage du JAR avec dépendances |
| Maven Jar Plugin | 3.5.1 | Packaging et manifeste du JAR |
| Redis | 8.12.0 observé | Liste persistante de messages |
| PostgreSQL | 18.7 observé | Stockage SQL des votes |
| curl | 8.18.0 observé | Sonde HTTP interne |

Le **JDK** comprend les outils de développement dont `javac`. La compilation
transforme les sources `.java` en bytecode `.class`, exécuté par la **JVM**.
Le **JRE** fournit l’environnement d’exécution, sans nécessiter les outils
de construction. Le `pom.xml` décrit identité du projet, dépendances,
versions et plugins Maven. `mvn package` exécute les phases de construction
nécessaires et produit les archives ; son succès ne prouve pas à lui seul
le traitement métier. Aucun test unitaire Worker n’est fourni.

Un **JAR** est une archive contenant classes et ressources, avec un manifeste
qui peut indiquer la classe principale (`worker.Worker`). Le JAR
`worker-jar-with-dependencies.jar` inclut les bibliothèques nécessaires :
`java -jar worker.jar` peut démarrer sans télécharger des dépendances Maven
au runtime. Cela ne dispense pas de la JVM ni des connexions aux services.

### 23.2. Runtime Temurin et reconstruction

Le Dockerfile définitif figure en section 8.4. La copie du `pom.xml` avant
les sources permet de réutiliser la couche `mvn dependency:go-offline`
si seuls les fichiers Java changent. Cette commande prépare les dépendances
et plugins ; elle ne garantit pas que toute construction future sera possible
sans réseau dans n’importe quel environnement.

Le second `FROM` repart d’un JRE propre. `COPY --from=builder` ne transfère
que le JAR : Maven, `javac`, les sources et les caches Maven du builder ne
sont pas copiés. Installer Maven dans le runtime ajouterait des composants
inutiles au traitement des votes, de la taille et de la maintenance.

`curl` est installé pour interroger le serveur HTTP Java depuis le conteneur.
`--no-install-recommends` évite les paquets seulement recommandés, tout en
conservant les dépendances nécessaires. Les index APT sont supprimés dans
le même `RUN` pour ne pas les conserver dans cette couche finale. Cela
n’efface pas les paquets installés et ne retire pas des couches antérieures.

| Audit runtime / build | Résultat consigné |
|---|---|
| Système du JRE | Ubuntu 26.04.1 LTS |
| Compte | `appuser:appgroup`, UID/GID 10001 |
| JAR | root:root, mode 0644, environ 3,3 Mio |
| Outils de construction | Maven et javac absents ; commande jar absente lors de l’audit initial |
| HTTP | curl initialement absent, puis installé et fonctionnel |
| Commande Java | Fonctionnelle, version 25.0.5.1 |
| Entrypoint hérité | `/__cacert_entrypoint.sh` |
| CMD | `java -jar worker.jar` |
| Reconstruction | 19,358 s ; étapes Maven réutilisées depuis le cache |
| Ancienne image | 504 624 326 octets |
| Nouvelle image | 497 661 594 octets |
| Couche curl | Environ 11,4 MB |

La différence est de −6 962 732 octets, environ −1,38 %. L’ajout de curl
ne démontre pas la cause de cette diminution globale : la base Temurin
mutable a aussi évolué lors de la construction. Aucun isolement expérimental
de cette cause n’a été réalisé. Ce build avec cache est distinct des builds
sans cache historiques du 1er décembre.

Le JAR appartient à root mais est lisible par appuser (0644). Le compte
applicatif n’a pas besoin de modifier son propre code. Le build effectue
les installations privilégiées, puis `USER appuser` réduit les permissions
au runtime. Le port 80 était accessible sans root dans l’espace réseau testé
(`ip_unprivileged_port_start=0`). `EXPOSE 80` décrit ce port ; aucun port
Worker n’est publié sur l’hôte.

#### Entrypoint hérité, certificats et PID 1

`ENTRYPOINT` définit le programme d’entrée de l’image ; `CMD` fournit la
commande par défaut qui lui est transmise dans cette configuration. Le
Dockerfile Worker conserve l’entrypoint Temurin et déclare le CMD en forme
exec, sans shell intermédiaire. Le script hérité termine par `exec` des
arguments : le processus Java devient PID 1, ce qui a été observé au runtime.

L’entrypoint audité gère optionnellement les certificats système via
`USE_SYSTEM_CA_CERTS`. Il peut préparer un truststore Java temporaire lorsque
le truststore d’origine n’est pas accessible en écriture, importer des CA
avec `keytool`, exporter `JRE_CACERTS_PATH` et ajuster/transmettre les options
Java via `JAVA_TOOL_OPTIONS`. La modification du magasin système nécessite
root. Ces chemins sont conditionnels : leur présence dans le script ne
prouve pas qu’ils ont tous été activés pendant le laboratoire.

Un truststore contient des autorités de confiance pour valider des
certificats. Il **n’active pas à lui seul TLS** dans les clients Jedis ou JDBC.
L’entrypoint Temurin ne garantit donc pas le chiffrement des échanges Redis
ou PostgreSQL ; le laboratoire PostgreSQL précédent observait SSL désactivé.

### 23.3. JVM, mémoire du processus et cgroups v2

La mémoire Java comporte plusieurs zones dont les limites et modes de
libération diffèrent :

| Zone | Contenu et rôle |
|---|---|
| Heap | Objets Java ; récupérés lorsqu’ils deviennent inaccessibles selon le travail du GC |
| Stack | Piles d’appels, variables et cadres d’exécution propres aux threads |
| Metaspace | Métadonnées des classes chargées, allouées hors heap |
| Mémoire native | JVM, bibliothèques, buffers natifs/directs et autres allocations hors heap |
| Autres coûts | Code compilé JIT, structures du GC, threads et bibliothèques chargées |

Le **Garbage Collector** récupère de la mémoire d’objets dans le heap ;
il ne contrôle pas toutes les allocations du processus et une baisse de
mémoire observée ne prouve pas à elle seule une collecte. Chaque thread
consomme aussi des ressources, notamment sa stack. La JVM peut réserver
une plage mémoire sans que toute cette plage soit immédiatement résidente.

La mémoire totale du processus et celle comptabilisée pour le conteneur
ne se limitent pas au heap. Le conteneur inclut aussi les autres processus,
les sondes et la mémoire comptabilisée par le noyau. `memory.current` et
la mesure présentée par `docker stats` peuvent différer par leur traitement
du cache ; elles ne sont pas interchangeables avec `-Xmx` ou le RSS.

Les **cgroups v2** permettent au noyau de comptabiliser et limiter les
ressources d’un groupe de processus. La JVM dispose de `UseContainerSupport`
pour détecter les contraintes de conteneur compatibles. Une limite Docker
et une option de heap sont deux protections complémentaires :

```yaml
JAVA_TOOL_OPTIONS: "-Xms32m -Xmx128m"
mem_limit: 256m
```

Ce fragment résume deux paramètres placés à des niveaux différents :
`JAVA_TOOL_OPTIONS` est dans `environment`, `mem_limit` est une propriété
du service (voir la configuration complète en 15.5).

`-Xms32m` fixe le heap initial à 32 Mio et `-Xmx128m` son maximum à 128 Mio.
La limite conteneur de 256 Mio laisse une marge nominale pour le hors heap,
les threads et les sondes ; cette marge n’est pas une garantie sous toutes
les charges. Sur un ordinateur annoncé à 8 Go de RAM (7,6 Gio observés),
le choix limite l’empreinte du Worker tout en conservant une marge pour
les autres services et applications. Il reste à valider sous charge réelle.

| Expérience JVM | Résultat observé |
|---|---|
| Sans limite mémoire explicite | Heap maximal estimé à 1,91 Gio |
| Docker `--memory 256m` | Heap maximal estimé à 121,81 Mio |
| Avec `-Xms32m -Xmx128m` | `MaxHeapSize=134217728` octets |
| Heap initial effectif | `InitialHeapSize=33554432` octets |
| Détection conteneur | `UseContainerSupport=true`, cgroups v2 |

Les estimations d’affichage de la JVM et les flags effectifs ont des formats
et périmètres différents ; les valeurs exactes des flags font foi pour
`Xms`/`Xmx`. L’option explicite Xmx prime sur le calcul ergonomique du heap
par pourcentage. Le laboratoire avec limite Docker observait 256 Mio de
mémoire et 512 Mio de mémoire + swap ; `mem_limit` seul ne signifie donc
pas que le swap est désactivé.

La **RAM** est la mémoire physique ; le **swap** permet au système de déplacer
certaines pages vers un support plus lent. Le swap n’ajoute pas du heap
sans limite et son utilisation peut augmenter la latence. Une
`OutOfMemoryError` Java peut signaler une allocation impossible dans une zone
JVM. Un **OOM Kill** est une décision du noyau qui tue un processus sous
pression mémoire, notamment quand sa limite de cgroup ne peut plus être
respectée. Un code de sortie isolé ne suffit pas à démontrer un OOM Kill :
vérifier `OOMKilled` et les événements de mémoire. Aucun OOM Kill n’a été
observé dans les scénarios Worker consignés.

Commandes de diagnostic à lancer dans le contexte indiqué en 23.13 :
`java -XshowSettings:vm -version` (heap), `-XshowSettings:system` (ressources
détectées), `-XX:+PrintFlagsFinal` (flags), fichiers cgroup (limite,
consommation, événements), `docker stats` (instantané conteneur), `free -h`
(RAM/swap hôte), `vmstat 1 5` (échantillon d’activité). Aucune de ces mesures
ponctuelles ne constitue un benchmark de charge.

### 23.4. Configuration Compose et isolation du laboratoire

Le service complet figure en section 15.5. Ses choix répondent aux besoins
suivants :

| Paramètre | Raison et portée |
|---|---|
| `build.context: ./worker` / `dockerfile: Dockerfile` | Construit l’image depuis les seules sources Worker |
| `image: popeye-worker:1.0` | Tag local de référence, remplaçable par un nouveau build |
| `REDIS_HOST: redis` | Résolution du service Redis par DNS interne Docker |
| `REDIS_PASSWORD` | Authentification Jedis, obligatoire pour cette configuration |
| `POSTGRES_HOST: postgres`, port `"5432"` | Connexion JDBC TCP au service PostgreSQL |
| `POSTGRES_DB` | Base applicative ciblée |
| `POSTGRES_USER` ← `POSTGRES_WORKER_USER` | Connexion en `popeye_worker`, sans privilèges administratifs |
| `POSTGRES_PASSWORD` ← `POSTGRES_WORKER_PASSWORD` | Secret propre à ce rôle, distinct de l’admin |
| `${VARIABLE:?message}` | Refuse l’interpolation si la variable est absente ou vide |
| `JAVA_TOOL_OPTIONS` | Transmet Xms/Xmx au démarrage Java |
| `mem_limit: 256m` | Limite de mémoire du conteneur, distincte du heap |
| `restart: "on-failure:5"` | Reprise après sortie en erreur, avec limite de tentatives Docker |
| `depends_on`, `service_healthy` | Attend Redis et PostgreSQL sains au démarrage piloté par Compose |
| `healthcheck` en forme CMD | Exécute curl directement, sans shell nécessaire |

Le DNS de service évite de figer les IP des conteneurs. Les connexions
applicatives utilisent TCP : Redis 6379, PostgreSQL 5432 ; le port 80 Worker
est réservé au serveur HTTP de supervision. La sonde utilise le loopback du
conteneur et n’a pas besoin d’une publication hôte. Les variables attendues
par le code Java sont `POSTGRES_USER` et `POSTGRES_PASSWORD`, d’où la
correspondance explicite avec les variables dédiées du fichier `.env`.
Ce fichier est ignoré ; ses valeurs ne figurent pas dans le dépôt. Les
variables d’environnement restent consultables par les administrateurs Docker
et ne constituent pas un coffre-fort à secrets.

#### Pourquoi un laboratoire séparé ?

Le laboratoire devait démontrer le traitement et les pannes sans consommer
la file historique principale ni modifier sa base. Il utilisait un projet
Compose distinct, un réseau propre, deux volumes physiques indépendants,
un override, les mêmes images et mécanismes d’initialisation, et des données
synthétiques. Poll n’était pas nécessaire pour les premiers essais injectés.

Avec des volumes à `name:` fixe, **changer seulement `-p` ne suffit pas** :
l’override doit redéfinir explicitement les noms physiques de `redis_data`
et `postgres_data`. Le laboratoire a contrôlé l’absence de ces nouveaux
volumes avant création, puis les montages et l’identifiant système du cluster.
Aucun volume précédent n’a été supprimé.

| Commande ou option | Effet |
|---|---|
| `docker compose -p NOM` | Sélectionne le nom du projet |
| `docker compose -f compose.yaml -f override.yaml` | Fusionne les fichiers dans cet ordre |
| `docker compose config --quiet` | Valide la configuration sans l’afficher ni démarrer de service |
| `docker compose up --wait` | Attend l’état attendu des services ; une sonde effective doit être vérifiée |
| `docker compose up --no-build` | Réutilise les images disponibles sans reconstruire |
| `docker compose up --no-deps` | Ne démarre pas les dépendances du service ciblé ; suppose leur disponibilité |
| `docker compose up --force-recreate` | Remplace les conteneurs ciblés ; ne supprime pas leurs volumes nommés |

Résultats du déploiement isolé (18.4–18.5) : Redis et PostgreSQL healthy
en 5,4/5,9 s, Worker healthy en environ 5,7 s ; schéma et rôles PostgreSQL
initialisés automatiquement ; base et file initialement vides. Cluster LAB
`7714724326373240870`, distinct du principal `7714634944212111398`.
Redis était authentifié, AOF activé avec `everysec`.

| Réseau LAB observé | Valeur |
|---|---|
| Bridge indépendant | `172.23.0.0/16` |
| Passerelle | `172.23.0.1` |
| Redis | `172.23.0.2` |
| PostgreSQL | `172.23.0.3` |
| Worker | `172.23.0.4` |

Ces adresses sont des observations de l’expérience, pas une configuration
à recopier. Le réseau bridge indépendant ne prouve pas une isolation réseau
avancée de l’ensemble de la future architecture.

### 23.5. Cycle interne, Redis et JDBC

Le code démarre d’abord un `HttpServer` Java sur le port 80, dans son thread
de fond, puis établit ses connexions Redis et PostgreSQL. La boucle métier :

1. Ouvre la connexion Redis, s’authentifie si un secret est configuré et vérifie PING.
2. Charge le pilote PostgreSQL et ouvre la connexion JDBC authentifiée.
3. Attend un élément de `votes` avec BLPOP.
4. Parse le JSON avec org.json et extrait `voter_id` et `vote`.
5. Prépare l’UPSERT, affecte les deux paramètres et exécute l’écriture.
6. Revient attendre le message suivant.

Les connexions sont réutilisées pour le traitement. Les boucles de connexion
initiale attendent une seconde entre les échecs pris en charge :
`JedisConnectionException` pour Redis, `SQLException` pour JDBC. Cela ne
signifie pas que toute erreur possible est réessayée indéfiniment.
Après une erreur fatale de la boucle métier, le code quitte avec `System.exit(1)`.

#### Liste Redis et attente bloquante

```text
RPUSH votes <message>   ajoute à droite
LPUSH votes <message>   ajoute à gauche
BLPOP votes 0           retire à gauche, attend sans délai d’expiration
LLEN votes             compte les éléments actuellement en attente
```

Avec des producteurs utilisant RPUSH et le consommateur BLPOP, l’ordre normal
est FIFO. Le timeout zéro de BLPOP signifie que le serveur peut conserver
la connexion bloquée jusqu’à un élément disponible, sans boucle permanente
de requêtes de polling. BLPOP est **destructif** : l’élément retiré n’est plus
dans la liste pendant l’écriture SQL. LPUSH remet en tête un message après
un échec SQL pris en charge ; cette politique ne garantit pas un ordre global
d’événements en cas de reprises ou de concurrence.

Jedis échange avec Redis via le protocole RESP sur TCP. `CLIENT LIST` a
relevé un client du Worker LAB en `cmd=blpop`, `flags=b` (bloqué),
`user=default`, `resp=2`, adresse `172.23.0.4`. `INFO clients` indiquait
`blocked_clients:1`. Le rôle Redis `default` ne doit pas être confondu avec
le compte SQL dédié `popeye_worker`. La sonde readiness ouvre sa propre
connexion Jedis pour ne pas réutiliser la connexion métier bloquée.

#### Requête préparée et UPSERT

```sql
INSERT INTO votes (id, vote)
VALUES (?, ?)
ON CONFLICT (id)
DO UPDATE SET vote = EXCLUDED.vote;
```

Les `?` sont des paramètres JDBC, pas des valeurs à coller directement dans
psql. `PreparedStatement.setString` transmet les données séparément de la
structure SQL, ce qui protège ces paramètres contre l’injection par
concaténation. Cela ne valide pas à lui seul les valeurs métier du JSON.
La clé primaire `id` déclenche le conflit : INSERT crée une ligne pour un
nouveau votant ; UPDATE remplace le choix de l’identifiant existant.
`EXCLUDED.vote` représente la valeur proposée par l’INSERT en conflit.

Le code ne désactive pas l’autocommit JDBC : chaque instruction réussie est
validée dans sa transaction. Aucune transaction distribuée ne lie cette
validation au retrait Redis. L’UPSERT évite les doublons de lignes par id,
mais ne garantit ni ordre des messages ni traitement exactly-once.

L’identité réelle a été contrôlée dans `pg_stat_activity` :
`usename=popeye_worker`, `application_name=PostgreSQL JDBC Driver`,
`client_addr=172.23.0.4`, `state=idle`, `wait_event_type=Client`,
`wait_event=ClientRead`. PostgreSQL attend une prochaine commande du client :
c’est cohérent avec un Worker momentanément en attente dans Redis,
sans prouver à lui seul l’état de cette attente, confirmé séparément côté Redis.

### 23.6. Validation fonctionnelle et intégrité des votes

Les injections ci-dessous concernent **uniquement un laboratoire isolé**
et un contexte Redis déjà authentifié, par exemple via `REDISCLI_AUTH`.
Elles ne doivent pas être exécutées par erreur sur la file principale :

```bash
redis-cli RPUSH votes '{"voter_id":"lab-worker-001","vote":"a"}'
redis-cli RPUSH votes '{"voter_id":"lab-worker-001","vote":"b"}'
```

Le premier message a été consommé, enregistré en une ligne SQL et la file
est revenue à zéro. Le second, pour le même id synthétique, a changé la
ligne en `b` sans doublon : le nombre de lignes est resté égal à un.

Au total, six messages pour cinq identifiants synthétiques distincts ont
produit les résultats suivants, lus via une connexion TCP `popeye_result` :

| Option | Votes |
|---|---:|
| A | 1 |
| B | 2 |
| C | 1 |
| D | 1 |
| Total | 5 |

`LLEN votes=0`. La requête de contrôle regroupe les lignes par choix et
compte les lignes de chaque groupe :

```sql
SELECT vote, COUNT(*) AS total
FROM public.votes
GROUP BY vote
ORDER BY vote;
```

`GROUP BY` constitue un groupe par valeur de `vote`, `COUNT(*)` compte les
lignes de ce groupe ; `ORDER BY` stabilise l’affichage. La lecture SQL avec
le rôle Result ne vaut pas intégration de l’application Node.js Result.
Le principal était alors intact, avec son message Redis historique encore
présent avant intégration intentionnelle du Worker.

### 23.7. Liveness, readiness et états Docker

`/healthz` répond 200 si le serveur HTTP Java répond, sans vérifier les
dépendances. `/readyz` retourne 200 si le PING Redis et la validité de la
connexion PostgreSQL sont confirmés ; sinon 503. Le serveur HTTP peut donc
rester vivant alors que la boucle métier ne peut plus enregistrer de vote.

| État | Signification |
|---|---|
| Processus démarré / conteneur running | Programme lancé ; ce n’est pas une preuve de disponibilité métier |
| Liveness 200 | Serveur HTTP vivant et joignable |
| Readiness 200 | Dépendances contrôlées disponibles au moment de la sonde |
| starting | Phase initiale du healthcheck, sans succès établi |
| healthy | État sain selon l’historique des sondes configurées |
| unhealthy | Nombre requis d’échecs consécutifs atteint ; le processus peut rester running |
| exited | Processus principal terminé ; consulter code de sortie et cause |

| Contexte | `/healthz` | `/readyz` |
|---|---:|---:|
| Dépendances opérationnelles | 200 | 200 |
| PostgreSQL interrompu, Worker encore actif | 200 | 503 |

La sonde utilise `curl --fail --silent --show-error --max-time 3` :
`--fail` rend les erreurs HTTP non réussies détectables par son code de
sortie, `--silent` retire la progression, `--show-error` conserve les erreurs,
`--max-time 3` borne l’appel à trois secondes. Docker autorise cinq secondes
pour toute l’exécution (`timeout`), lance la sonde toutes les dix secondes
(`interval`) et marque unhealthy après cinq échecs consécutifs (`retries`).
La période initiale de trente secondes (`start_period`) tolère les échecs
au démarrage ; un succès peut établir healthy avant son terme.
Ces paramètres ne sont pas une borne précise de reprise métier.

`depends_on` gère les conditions initiales lors de l’opération Compose ;
le healthcheck observe la disponibilité ; `restart` agit sur une sortie du
processus. Aucun de ces réglages ne crée une garantie de disponibilité
permanente. Docker ne redémarre pas un conteneur uniquement parce qu’il
est unhealthy.

### 23.8. Résilience : pannes contrôlées et reprises manuelles

Les deux premiers scénarios du laboratoire utilisaient **restart=no**.
Les commandes d’arrêt et de reprise concernaient le projet LAB sélectionné
avec son nom et son override, sans toucher aux services principaux.

#### Arrêt de Redis (18.7)

| Étape | Observation |
|---|---|
| État initial | 5 votes SQL, file vide, trois services healthy, RestartCount 0 |
| Arrêt volontaire Redis | 0,300 s, sortie 0 |
| Worker | Rupture Jedis dans BLPOP : `Unexpected end of stream`, sortie 1 |
| Mémoire / reprise automatique | OOMKilled false ; aucun redémarrage à ce stade |
| Redis rétabli | Healthy après 5,326 s ; Worker toujours arrêté |
| Relance manuelle Worker | Healthy après 5,806 s ; readiness 200 |
| Vote de contrôle après reprise | 6 votes SQL, A1/B2/C1/D2, file vide |

La fermeture de la connexion TCP interrompt l’attente BLPOP. L’exception
remonte à la capture globale qui affiche l’erreur puis appelle
`System.exit(1)`. Redis s’est arrêté proprement avec code zéro ; le Worker
s’est arrêté en erreur avec code un. Le retour de Redis ne suffit pas à
relancer un Worker déjà terminé sans politique restart.
La file étant vide au début, ce scénario ne prouve pas une récupération
de message en cours de traitement.

#### Arrêt de PostgreSQL, sonde puis remise en file (18.8)

PostgreSQL s’est arrêté volontairement en 0,258 s avec code zéro. Le Worker
est resté running, liveness 200 et readiness 503. Son historique de sondes
montre la transition effective :

| Heure affichée dans le relevé | FailingStreak | État |
|---|---:|---|
| 16:29:08 | 2 | healthy |
| 16:29:18 | 3 | healthy |
| 16:29:28 | 4 | healthy |
| 16:29:38 | 5 | unhealthy |
| 16:29:48 | 6 | unhealthy |
| 16:29:58 | 7 | unhealthy |
| 16:30:09 | 8 | unhealthy |

Ces heures sont celles du relevé fourni, sans conversion de fuseau supposée.
Le Worker n’a pas été redémarré par le seul passage à unhealthy.
Lors de l’injection d’un vote synthétique `c`, la connexion JDBC fermée
provoque dans `prepareStatement`, appelé par `updateVote` :

```text
org.postgresql.util.PSQLException:
This connection has been closed.
```

Le message avait été retiré par BLPOP ; sur `SQLException`, Worker a tenté
`LPUSH` du JSON original puis a quitté avec code 1. Redis contenait alors
un message (`LLEN=1`), retrouvé identique. Aucun OOM Kill ni redémarrage
automatique n’a été observé à cette étape.

PostgreSQL est redevenu healthy après 5,827 s : les six votes précédents
étaient présents, le nouveau vote absent, et le message encore dans Redis.
Après relance manuelle, Worker était healthy en 5,837 s et a consommé le
message **sans réinjection**. Le résultat était sept votes, A1/B2/C2/D2,
file vide et trois services LAB healthy. Cette succession prouve la
récupération du message dans cette panne contrôlée précise, sans garantir
tous les scénarios possibles de perte ou de duplication.

### 23.9. Politique de redémarrage automatique

| Politique | Comportement général |
|---|---|
| `"no"` | Aucun redémarrage automatique |
| `on-failure` | Redémarrage après sortie non nulle, sans plafond explicite de tentatives |
| `"on-failure:5"` | Même condition, avec maximum de tentatives Docker configuré à cinq |
| `always` | Redémarrage quel que soit le code de sortie, sous réserve des règles d’arrêt manuel Docker |
| `unless-stopped` | Redémarrage sauf arrêt explicite ; conserve cet arrêt lors du redémarrage du démon |

Worker retient `on-failure:5` pour reprendre après une exception fatale
sans masquer un échec répété par une politique sans plafond explicite.
Un arrêt manuel n’est pas un échec applicatif à redémarrer immédiatement ;
`on-failure` ne garantit pas non plus un démarrage après redémarrage du démon.
Les détails de temporisation Docker ne doivent pas être confondus avec
les boucles internes Java.

En 18.9, le Worker LAB a été recréé en 6,434 s : healthy, RestartCount 0,
MaximumRetryCount 5 et limite mémoire 268 435 456 octets. L’arrêt de Redis
a provoqué l’exception Jedis puis un redémarrage automatique unique :
**RestartCount=1**. Le nouveau processus Java attendait Redis dans sa
boucle de connexion. Redis était rétabli en 5,333 s, puis Worker healthy
sans intervention manuelle. Un nouveau vote a été traité : huit votes,
A2/B2/C2/D2, file vide, OOMKilled false.

Deux mécanismes se complètent : Docker recrée le processus après sortie en
erreur ; Java attend ensuite les dépendances selon les exceptions prises
en charge par ses boucles. La limite de cinq tentatives Docker ne limite
pas ces tentatives Java tant que le processus reste vivant. **L’épuisement
des cinq tentatives Docker n’a pas été testé.**

### 23.10. Limites de livraison et améliorations envisagées

Le mécanisme actuel ne garantit pas une livraison exactly-once :

- BLPOP retire le message avant le COMMIT SQL. Un crash dans cet intervalle
  peut perdre le message sans déclencher le code de récupération.
- LPUSH est une tentative best effort dans la capture de `SQLException`.
  Si Redis est également indisponible, la remise en file peut échouer.
- Une erreur de parsing JSON survient avant cette capture SQL et peut
  arrêter Worker sans remise en file du message.
- Un résultat SQL incertain après rupture de connexion peut provoquer une
  reprise alors que l’écriture a eu lieu. L’UPSERT réduit les doublons de
  lignes par id sans prouver un unique traitement d’événement.
- LPUSH, reprises ou concurrence peuvent changer l’ordre d’application des
  mises à jour. Un ancien message rejoué peut remplacer un choix plus récent.
- Aucune transaction distribuée atomique ne lie Redis et PostgreSQL.
- L’AOF `everysec` ne supprime pas toute fenêtre de perte lors d’une panne.

Pistes futures, **non implémentées** : Redis Streams avec Consumer Groups
et accusés de réception, file intermédiaire de traitement avec reprise,
Dead Letter Queue pour messages invalides, retry avec backoff,
identification/ordonnancement des événements, métriques et observabilité.
Ces mécanismes nécessiteraient leur propre conception et leurs tests ;
leur simple adoption ne suffirait pas à prouver exactly-once de bout en bout.
Le code applicatif Epitech n’a pas été modifié dans ce chantier documentaire.

### 23.11. Intégration principale et validation navigateur

Après validation LAB et contrôle de l’état initial, seule l’intégration
principale du Worker a été demandée avec l’image déjà construite :

```bash
docker compose up \
    -d \
    --no-build \
    --no-deps \
    --wait \
    --wait-timeout 60 \
    worker
```

Cette commande figure comme trace et procédure de déploiement volontaire ;
elle n’a pas été exécutée à nouveau pendant la rédaction.
En 18.10, durée totale 5,916 s, Worker healthy, endpoints 200.
Poll, Redis et PostgreSQL n’ont pas été recréés. Quatre services étaient
healthy. L’état SQL/Redis avant et après montre une consommation intentionnelle
du message historique, sans perdre la donnée SQL précédente :

| État | Votes SQL | Répartition | Messages Redis |
|---|---:|---|---:|
| Avant Worker principal | 1 | B1 | 1, option a |
| Après consommation historique | 2 | A1/B1 | 0 |

La simple capture de Poll avec Ansible sélectionné n’avait pas d’abord
prouvé un nouveau POST. La validation 18.11 a ensuite confirmé deux messages
successifs depuis [Poll local](http://localhost:8081) : `a` (Ansible), puis
`c` (Puppet), avec le même **nouvel** identifiant navigateur, distinct de
l’historique. Les logs ont confirmé les deux traitements, sans reproduire
cet identifiant réel dans la documentation.

L’INSERT du premier message a fait passer le total de deux à trois lignes ;
l’UPSERT du second a modifié cette troisième ligne, sans en créer une quatrième.

| Option finale | Votes | Pourcentage arrondi |
|---|---:|---:|
| Ansible (a) | 1 | 33,33 % |
| Chef (b) | 1 | 33,33 % |
| Puppet (c) | 1 | 33,33 % |
| SaltStack (d) | 0 | 0 % |
| Total | 3 | 100 % |

Les pourcentages par option sont arrondis (somme affichée 99,99 %).
La file Redis finale est vide. La chaîne navigateur → PostgreSQL est
validée dans cette expérience du 2 décembre. L’interface Result est ensuite
validée le 3 décembre (section 24).

### 23.12. Ressources et avertissements connus

| Worker LAB | Observation initiale | Après traitement |
|---|---:|---:|
| Mémoire docker stats | 117,3 Mio | 63,28 Mio |
| Limite | 256 Mio | 256 Mio |
| CPU | 0,04 % | 0,06 % |
| PIDS | 17 | 17 |
| Événements OOM Kill | 0 | 0 |

La baisse de 54,02 Mio est une différence entre deux instantanés ; elle
n’est pas attribuée exclusivement au Garbage Collector. Au déploiement,
`memory.current` indiquait 132 317 184 octets (environ 126,19 Mio), distincts
des 117,3 Mio de `docker stats`. Les compteurs cgroup étaient à zéro.
PIDS compte les tâches rapportées, incluant des threads ; il ne signifie
pas que 17 JVM distinctes tournent.

| Infrastructure principale, instantané final | Mémoire observée |
|---|---:|
| Poll | 64,19 Mio |
| PostgreSQL | 16,29 Mio |
| Redis | 3,188 Mio |
| Worker | 61,6 Mio |
| Somme des quatre conteneurs | 145,268 Mio |

Worker principal : CPU 0,05 %, 61,6/256 Mio (24,06 %), RestartCount 0,
OOMKilled false, appuser UID/GID 10001. Hôte : 7,6 Gio RAM, environ 2 Gio
disponibles, 4 Gio de swap dont 294 Mio libres à cet audit. Les autres
laboratoires et processus hôte ne figurent pas dans cette somme des quatre
conteneurs. Les relevés précédents de swap étaient différents ; on ne les
interprète pas comme une mesure de charge soutenue. Aucun test intensif ni
benchmark de capacité n’a été effectué.

#### SLF4J et diagnostics non bloquants

```text
SLF4J: Failed to load class "org.slf4j.impl.StaticLoggerBinder".
SLF4J: Defaulting to no-operation (NOP) logger implementation.
```

SLF4J est une façade de journalisation utilisée par des bibliothèques.
L’absence de liaison compatible fait utiliser une implémentation NOP :
ces journaux ne sont pas émis. L’application continue à fonctionner et ses
propres sorties `System.err` restent visibles, mais la visibilité des
bibliothèques est réduite. Le `pom.xml` fourni n’a pas été modifié pour
ajouter une implémentation dans cette phase.

L’avertissement historique Redis est toujours connu :

```text
volume "popeye_redis_data" already exists but was not created by Docker Compose
```

Ce volume a été créé manuellement lors de la restauration précédente.
Sa déclaration reste non externe pour permettre une création automatique
sur une nouvelle installation. Ne pas supprimer le volume pour faire
disparaître le message (voir 15.12).

Les avertissements UID 10001 supérieur à `SYS_UID_MAX`, les adaptations
`debconf` en environnement APT non interactif et les locales PostgreSQL
Alpine n’ont pas bloqué les scénarios validés. Ils doivent être interprétés
avec les contrôles fonctionnels, sans transformer toute ligne d’avertissement
en cause supposée d’une panne.

### 23.13. Commandes de diagnostic à maîtriser

Les commandes ci-dessous ciblent le **projet principal courant**. Pour un
LAB, reprendre le nom de projet et l’override réellement utilisés, sans
inventer de chemin ni compter sur `-p` seul pour isoler des volumes fixes.
Aucun de ces exemples ne doit afficher `.env` ou l’environnement complet.

```bash
docker compose config --quiet
docker compose ps -a
docker compose exec -T worker id
docker compose exec -T worker cat /proc/1/comm
docker compose exec -T worker curl -fsS http://127.0.0.1:80/healthz
docker compose exec -T worker curl -fsS http://127.0.0.1:80/readyz
docker compose exec -T worker java -XshowSettings:vm -version
docker compose exec -T worker java -XshowSettings:system -version
docker compose exec -T worker sh -c 'java -XX:+PrintFlagsFinal -version 2>&1 | grep -E "InitialHeapSize|MaxHeapSize|UseContainerSupport"'
docker compose exec -T worker cat /sys/fs/cgroup/memory.max
docker compose exec -T worker cat /sys/fs/cgroup/memory.current
docker compose exec -T worker cat /sys/fs/cgroup/memory.events
docker stats --no-stream
free -h
vmstat 1 5
```

`java ... -version` démarre une **nouvelle JVM de diagnostic**, pas une
inspection directe du heap vivant du PID 1. Elle reprend l’environnement
et les contraintes du conteneur, mais consomme elle-même de la mémoire.
`memory.max` est attendu à 268435456 octets dans cette configuration ;
`memory.current` varie ; vérifier `oom`/`oom_kill` dans `memory.events`.
Les endpoints normaux renvoient 200 ; `curl -f` échoue sur readiness 503.

Inspection ciblée de l’état, de la politique et des montages :

```bash
docker inspect "$(docker compose ps -a -q worker)" \
    --format 'Status={{.State.Status}} Exit={{.State.ExitCode}} OOM={{.State.OOMKilled}} Restarts={{.RestartCount}}'
docker inspect "$(docker compose ps -a -q worker)" \
    --format 'Restart={{json .HostConfig.RestartPolicy}} Memory={{.HostConfig.Memory}}'
docker inspect "$(docker compose ps -q worker)" --format '{{json .State.Health}}'
docker network inspect popeye_default --format '{{json .IPAM.Config}}'
docker volume inspect popeye_redis_data popeye_postgres_data \
    --format 'Name={{.Name}} Driver={{.Driver}} Created={{.CreatedAt}}'
```

Les noms physiques des ressources sont ceux du principal ; les adapter
aux noms réellement vérifiés dans le LAB. La forme `ps -a -q` permet aussi
d’examiner un Worker arrêté. Ne pas publier un `docker inspect` intégral
ou un `docker compose config` résolu qui peut contenir des mots de passe.

Les commandes de logs nécessaires au diagnostic sont :

```bash
docker compose logs --tail 50 worker
docker compose logs --since 2m worker
```

Les exécuter dans un terminal privé : le code fourni écrit l’identifiant
du votant dans ses messages de traitement. Masquer ces identifiants avant
toute copie, capture ou publication. Le README ne reproduit aucun identifiant
navigateur réel. Les exemples `lab-*` sont des données synthétiques.

Contrôles Redis avec l’authentification déjà configurée via `REDISCLI_AUTH` :

```bash
docker compose exec -T redis redis-cli PING
docker compose exec -T redis redis-cli LLEN votes
docker compose exec -T redis redis-cli INFO clients
```

PING doit répondre PONG ; LLEN mesure seulement la file en attente et ne
prouve pas, seul, une écriture SQL réussie. `CLIENT LIST` permet d’identifier
le client bloqué BLPOP, mais ses métadonnées sont à garder dans le diagnostic
privé. `LRANGE votes 0 -1` révèle les messages et les identifiants : le
réserver aux données synthétiques du LAB. RPUSH/LPUSH modifient la file et
ne sont pas des commandes d’observation ; leurs usages sont expliqués en 23.5.

Pour inspecter les sessions et l’agrégation sans afficher les identifiants
réels de votants, utiliser une session psql d’administration existante,
puis une session de lecture autorisée pour l’agrégation :

```sql
SELECT current_user;
SELECT pid, usename, application_name, client_addr, state,
       wait_event_type, wait_event
FROM pg_stat_activity
WHERE usename = 'popeye_worker';

SELECT vote, COUNT(*) AS total
FROM public.votes
GROUP BY vote
ORDER BY vote;
```

Comparer identité JDBC, file et résultats SQL est plus probant qu’un simple
état healthy. Pour l’intégrité après reprise, vérifier aussi les données
précédentes, la ligne attendue et l’absence de doublon dans un contexte
synthétique. Ne pas exposer les mots de passe ou vérificateurs SCRAM.

## 24. Result — intégration et validation des cinq services

### 24.1. Sources, périmètre et état consolidé

Cette phase croise les fichiers existants de `feature/result`, les résultats
fournis et le [cahier de laboratoire POPEYE](https://app.notion.com/p/4287c14284a1817b9b58e3957c2354c9?pvs=204),
chapitre 19 jusqu’à **19.15**, le 3 décembre 2026. La pièce jointe de demande
s’interrompt au début du scénario PostgreSQL ; les sections ultérieures du
cahier complètent les preuves de reprise et de validation finale.
La numérotation disponible du cahier présente des sauts : aucune expérience
manquante n’est inventée pour les combler.

| Périmètre | État attesté à la clôture 19.15 |
|---|---|
| Principal | Poll, Redis, Worker, PostgreSQL, Result healthy |
| Interfaces | Poll `127.0.0.1:8081`, Result `127.0.0.1:8082` |
| Connexion SQL Result | Rôle dédié `popeye_result`, lecture seule sur votes |
| Chaîne métier | Deux votes successifs du même nouvel utilisateur, INSERT puis UPSERT |
| État SQL final | A1 / B1 / C2 / D0, total 4 |
| File Redis finale | `LLEN votes=0` |
| Affichage final | 4 votes, A25 % / B25 % / C50 % / D0 %, actualisation automatique confirmée |
| Livraison globale | Reconstruction finale sans cache et déploiement complet vierge à valider |

Le chantier technique ajoute **59 lignes dans compose.yaml, sans suppression**
(19.4 et 19.15). Le Dockerfile Result et le code applicatif restent inchangés.
Ce chiffre décrit le diff technique de l’intégration, pas la taille du diff
README de cette consolidation. Aucune commande de publication ni expérience
runtime n’est exécutée pendant la rédaction.

### 24.2. Architecture Node.js, Express et navigateur

| Fichier ou composant | Rôle |
|---|---|
| `result/server.js` | Serveur HTTP Express, client PostgreSQL, agrégation périodique, Socket.IO et endpoints de santé |
| `result/views/index.html` | Structure de la page, libellés, pourcentages, total et chargement des scripts |
| `result/views/app.js` | Client Socket.IO, réception des scores, calcul des pourcentages et mise à jour AngularJS |
| `result/views/stylesheets/style.css` | Présentation des résultats |
| `package.json` | Dépendances déclarées et commandes npm |
| `package-lock.json` | Arbre de dépendances verrouillé pour npm ci |
| Express | Routes HTTP et exposition des ressources statiques |
| `pg` | Client PostgreSQL Node.js, ici un `pg.Client` unique |
| `async` | Tentatives de connexion initiale à la base |
| Socket.IO / Engine.IO | Événements et transport de la communication navigateur/serveur |

Versions installées relevées : Express 5.2.1, async 3.2.6, pg 8.23.0,
Socket.IO 4.8.4. Le lockfile inspecté est de version 3 et comporte 105 entrées,
racine incluse. Les plages déclarées dans package.json (section 9) et les
versions exactes installées sont deux niveaux de description différents.

Le serveur crée le serveur HTTP et lui attache Socket.IO. Il démarre l’écoute
sur le port 80 et lance la connexion PostgreSQL avec `async.retry` :
jusqu’à 1000 tentatives initiales espacées de 1000 ms, auxquelles s’ajoute
la durée de chaque tentative. Ce n’est donc pas une garantie de délai
maximal exact à 1000 secondes. Après connexion, `dbClient` est affecté et
l’agrégation démarre :

```sql
SELECT vote, COUNT(id) AS count
FROM votes
GROUP BY vote;
```

La clé primaire rend id non nul : COUNT(id) compte ici les lignes de chaque
choix, comme COUNT(*) sur ce schéma. Les absences de groupe sont complétées
par zéro pour a/b/c/d dans l’objet JavaScript. Le pilote retourne les comptes
convertis ensuite en nombres par le code. `scores` transporte cet objet
sous forme de **chaîne JSON**, parsée par le navigateur.

Après chaque requête réussie, le serveur émet `scores` à ses clients, puis
programme la prochaine requête avec `setTimeout(..., 1000)`. L’intervalle
réel inclut requête, callbacks et attente : ce n’est ni une mesure à la
milliseconde près, ni une notification PostgreSQL déclenchée par chaque vote.
Une erreur de connexion établie ou une erreur d’agrégation entraîne
`process.exit(1)` dans le code fourni.

Le client `views/app.js` écoute `message`, puis `scores`, parse le JSON et
met à jour le scope AngularJS avec `$scope.$apply`. Il calcule total,
pourcentages et dimensions des blocs colorés. Les libellés de l’interface
Result sont fixes : les variables OPTION_A à OPTION_D de Poll ne sont pas
transmises automatiquement à cette page.

#### V8, event loop et libuv

V8 exécute JavaScript, compile/optimise le code et gère le heap et son GC.
La boucle d’événements Node.js organise callbacks, timers et notifications
asynchrones. Le code JavaScript principal n’exécute pas plusieurs callbacks
en parallèle dans une même boucle ; une opération synchrone longue peut
bloquer la progression des requêtes et des sondes.

libuv fournit des mécanismes de boucle d’événements et d’I/O multiplateformes.
Les sockets peuvent attendre des événements sans bloquer toute la boucle ;
certaines opérations sont déléguées à des threads. Cela ne signifie ni que
toute opération Node.js utilise le pool de threads, ni que tout le processus
est composé d’un seul thread. Les requêtes pg sont asynchrones du point de
vue JavaScript et les scores sont envoyés lorsque leurs promesses aboutissent.

#### HTTP, polling, WebSocket, Engine.IO et Socket.IO

| Terme | Ce qu’il décrit |
|---|---|
| HTTP classique | Requête suivie d’une réponse, par exemple GET / pour le HTML |
| HTTP long polling | Requêtes de réception pouvant rester en attente de données, puis renouvelées |
| WebSocket | Transport bidirectionnel persistant après son établissement |
| Engine.IO | Session de transport, handshake, paquets et heartbeat ; peut utiliser polling ou WebSocket |
| Socket.IO | Événements, namespaces et autres mécanismes applicatifs au-dessus d’Engine.IO |

Socket.IO n’est pas simplement un serveur WebSocket brut. Un événement
`scores` peut être livré via polling. Le client fourni **force**
`transports:['polling']` : ce choix observé dans le fichier explique le
transport utilisé. L’offre d’upgrade WebSocket dans le handshake serveur
ne prouve pas qu’une communication WebSocket a ensuite été établie.
La lecture SQL périodique du serveur et le long polling de transport sont
également deux mécanismes distincts.

### 24.3. Dockerfile, dépendances et runtime

Le Dockerfile de la section 9.3 conserve la base `node:24-slim` et le
répertoire `/app`. `NODE_ENV=production` indique le contexte d’exécution ;
`npm ci --omit=dev` installe l’arbre conforme au lockfile en omettant les
dépendances de développement sur disque. Le rôle de npm ci et sa différence
avec npm install sont conservés en 9.5. Le lockfile fait foi pour l’installation,
mais ne fige pas à lui seul la base Docker mutable ni tous les composants système.

Les manifestes sont copiés avant le code pour réutiliser la couche des
dépendances lorsque seuls server.js ou les ressources changent. Les copies
explicites intègrent le serveur et views. `.dockerignore` exclut notamment
node_modules local, caches, couverture, logs et fichiers .env du contexte
Result : les modules sont installés dans l’image et les secrets restent hors
contexte. `.gitignore` et `.dockerignore` ont des finalités différentes.

`USER node` utilise le compte existant UID/GID 1000. Les fichiers restent
lisibles sans besoin de les modifier. `EXPOSE 80` décrit le port ; la
publication locale est définie par Compose. Le paramètre réseau observé
`ip_unprivileged_port_start=0` permet cette écoute non-root dans notre
environnement, sans généraliser à tous les hôtes.

| Audit de l’image Result | Version ou valeur observée |
|---|---|
| Base système de l’image auditée | Debian 12 |
| Node.js | 24.23.0 |
| npm | 11.21.3 |
| V8 | 13.6.233.17-node.66 |
| libuv | 1.52.1 |
| OpenSSL | 3.5.9 |
| Undici | 7.30.2 |
| Taille de l’image auditée | 356 797 759 octets |
| Utilisateur | node, UID/GID 1000 |
| curl / wget | Absents, aucune installation nécessaire pour la sonde choisie |

Ces versions sont celles du runtime inspecté ; node:24-slim est un tag
mutable. OpenSSL est une bibliothèque cryptographique disponible ; sa
présence ne prouve pas l’activation TLS pour la connexion PostgreSQL.
Undici est le client HTTP utilisé par le fetch natif de cette version Node.js.

L’entrypoint officiel `/usr/local/bin/docker-entrypoint.sh` peut préfixer
`node` si le premier argument est une option ou une commande non exécutable/
inconnue, puis termine par `exec`. Avec `CMD ["node", "server.js"]`, le
processus est donc Node.js sans shell intermédiaire persistant. Le contrôle
runtime a relevé PID 1 avec cmdline `node server.js` ; `/proc/1/comm`
affichait `MainThread`. Ce nom de thread ne contredit pas la commande réelle.
PID 1 reçoit les signaux ; cela ne prouve pas que le code traite correctement
un arrêt gracieux, qui reste une limite observée du LAB.

### 24.4. Heap V8, RSS et limite conteneur

| Notion | Signification |
|---|---|
| Heap V8 | Zones d’objets JavaScript gérées par V8 |
| Young generation | Zone adaptée aux allocations récentes, souvent de courte durée |
| Old generation | Objets ayant survécu et allocations de plus longue durée |
| GC | Récupération des objets devenus inaccessibles ; ne gère pas toute la mémoire du processus |
| RSS | Pages du processus résidentes en RAM, au-delà du seul heap JavaScript |
| Mémoire native / externe | Bibliothèques, stacks, code, buffers et allocations hors heap V8 |
| Buffers / ArrayBuffers | Données pouvant peser sur la mémoire externe ; les compteurs ne se somment pas naïvement |
| Cgroup | Comptabilisation et limite des processus du conteneur par le noyau |

`--max-old-space-size=128` limite **l’ancienne génération**, pas exactement
tout le heap ni toute la mémoire Node.js. Le heap total maximal V8 peut
donc être supérieur à 128 Mio. Les allocations natives, Buffers, stacks et ressources chargées ajoutent
des coûts hors de cette seule ancienne génération.

| Expérience de diagnostic | Résultat observé |
|---|---|
| Sans limite explicite du conteneur | Heap limit 2 348 810 240 octets (2240 Mio), RSS environ 42,62 Mio |
| Conteneur limité à 256 Mio, sans NODE_OPTIONS | Heap V8 maximal 259 Mio, RSS environ 42,47 Mio |
| Avec `NODE_OPTIONS=--max-old-space-size=128` | Heap V8 maximal 131 Mio, RSS environ 42,53 Mio |
| Limite cgroup | 268 435 456 octets |
| Événements mémoire pendant ces diagnostics | Tous à zéro dans les relevés |

Le heap maximal **259 Mio** observé sous limite Docker de 256 Mio ne doit
pas être transformé en recommandation : une limite ergonomique annoncée
par V8 n’est pas une garantie que l’ensemble du processus tient dans le
cgroup. Elle n’est pas non plus une allocation effective déjà consommée.
La combinaison retenue est :

```yaml
# Sous environment du service Result
NODE_OPTIONS: "--max-old-space-size=128"
# Propriété du service, hors environment
mem_limit: 256m
```

Le fragment illustre les deux niveaux ; leur emplacement exact figure en
15.5. La marge entre ancienne génération et conteneur laisse de la place
aux autres zones, sans garantir l’absence d’OOM sous toute charge. Une
sonde `node -e` lance un second processus Node.js dans le même conteneur ;
sa consommation est aussi comptabilisée et doit être considérée.

`process.memoryUsage()` fournit un instantané du processus qui l’appelle ;
`v8.getHeapStatistics()` décrit le heap du moteur V8 de ce processus, pas
la consommation de toute l’infrastructure. RSS et memory.current ont des
règles de comptabilisation différentes et ne sont pas directement comparables.
Les mesures ci-dessus concernent des processus de diagnostic, pas un profil
continu du serveur Result sous charge.

Une erreur d’allocation V8 et un OOM Kill ne sont pas interchangeables.
Le noyau peut tuer un processus lorsque la limite cgroup ne peut plus être
respectée. Vérifier `OOMKilled` et `memory.events` plutôt que déduire un
OOM d’un simple code 137. Aucun OOM n’est enregistré dans les scénarios
Result consignés. Ces essais restent ponctuels, sans benchmark de charge.

### 24.5. Compose, dépendances et moindre privilège

La configuration exacte est intégrée en 15.5 ; elle ajoute Result sans
modifier les services précédents ni les deux volumes existants :

| Paramètre | Choix et justification |
|---|---|
| build / image | Contexte ./result, Dockerfile existant, tag popeye-result:1.0 |
| Publication | `127.0.0.1:8082:80`, accès local à l’interface |
| PostgreSQL | DNS `postgres`, port interne 5432, base obligatoire |
| Identité | `POSTGRES_USER` alimenté par POSTGRES_RESULT_USER |
| Secret | `POSTGRES_PASSWORD` alimenté par POSTGRES_RESULT_PASSWORD |
| Mémoire | NODE_OPTIONS old-space 128 Mio, mem_limit 256 Mio |
| Reprise | `restart: "on-failure:5"` |
| Dépendance | PostgreSQL avec `condition: service_healthy` |
| Sonde | HTTP readiness par fetch natif Node.js |

Result lit les votes en base ; il ne lit ni Redis ni l’état interne Worker.
Il ne dépend donc pas directement de ces deux services pour démarrer ou
servir des scores déjà présents. Leur indisponibilité peut empêcher de
nouveaux votes d’arriver sans rendre impossible la lecture des anciens.
Aucun volume Result n’est nécessaire : son code est dans l’image, ses
résultats sont recalculés depuis PostgreSQL et le stockage durable reste
centralisé dans le volume SQL. Les logs sont consultables via Docker.

Les variables `${VARIABLE:?message}` font échouer la configuration si la
valeur est vide ou absente. Le fichier .env est ignoré par Git ; ni ce
fichier ni l’environnement d’un conteneur ne constituent un coffre-fort.
Un accès privilégié Docker permet d’obtenir des informations sensibles.

#### Séparation des comptes et validation SQL

| Identité | Fonction et droits utiles |
|---|---|
| Administrateur `popeye` | Administration du cluster ; jamais utilisé comme compte applicatif Result |
| `popeye_worker` | CONNECT, USAGE, SELECT/INSERT/UPDATE sur votes |
| `popeye_result` | CONNECT, USAGE, SELECT ; aucune écriture sur votes |

En 19.5, `has_table_privilege` a confirmé pour Result : SELECT vrai,
INSERT/UPDATE/DELETE/TRUNCATE faux. Il s’agit du contrôle des droits effectifs,
complété par les tests négatifs historiques de la phase PostgreSQL.

```sql
SELECT
  has_table_privilege('popeye_result', 'public.votes', 'SELECT') AS can_select,
  has_table_privilege('popeye_result', 'public.votes', 'INSERT') AS can_insert,
  has_table_privilege('popeye_result', 'public.votes', 'UPDATE') AS can_update,
  has_table_privilege('popeye_result', 'public.votes', 'DELETE') AS can_delete,
  has_table_privilege('popeye_result', 'public.votes', 'TRUNCATE') AS can_truncate;
```

`pg_stat_activity` a montré la connexion réelle Result en `popeye_result`,
IP LAB `172.23.0.5`, état idle, attente ClientRead. Worker apparaissait
séparément en `popeye_worker`, application PostgreSQL JDBC Driver.
Ces IP varient selon les recréations. ClientRead signifie que PostgreSQL
attend une nouvelle requête du client, cohérent entre deux agrégations.

L’authentification TCP s’appuie sur SCRAM-SHA-256 et la politique HBA de la
phase PostgreSQL. SCRAM ne chiffre pas tout le trafic ; aucune preuve
nouvelle de chiffrement TLS n’est revendiquée pour Result.

### 24.6. Healthcheck natif et états de santé

Le contrôle réutilise le runtime déjà présent, sans ajouter curl ou wget :

```javascript
fetch('http://127.0.0.1:80/readyz',
      {signal: AbortSignal.timeout(3000)})
  .then(r => process.exit(r.ok ? 0 : 1))
  .catch(() => process.exit(1));
```

`fetch` effectue la requête ; `AbortSignal.timeout(3000)` l’annule après
trois secondes. Une réponse HTTP 503 est une réponse reçue, pas nécessairement
un rejet de la promesse : `response.ok` vérifie le statut 2xx. Le code
quitte avec 0 sur succès, 1 sur statut non réussi ou erreur réseau/timeout.
Cette logique est exécutée par `node -e` en forme CMD dans la sonde Compose.

| Paramètre | Valeur et rôle |
|---|---|
| interval | 10 s entre les contrôles selon la planification Docker |
| timeout | 5 s pour l’exécution complète de la sonde |
| retries | 5 échecs consécutifs avant unhealthy |
| start_period | 30 s de tolérance initiale des échecs ; un succès peut établir healthy avant le terme |

Le délai HTTP de trois secondes laisse une marge sous le timeout Docker
de cinq secondes. Les tests synthétiques du 19.2–19.3 ont validé :

| Situation | Code retour |
|---|---:|
| Serveur simulé répondant 200 | 0 |
| Serveur absent / connexion impossible | 1 |
| Serveur simulé répondant 503 | 1 |

Puis l’application réelle a répondu HTTP 200 sur `/healthz`, `/readyz` et `/`.
`healthz` confirme le fonctionnement du serveur HTTP ; `readyz` exige
`dbClient` et un `SELECT 1` réussi. Cela vérifie une dépendance disponible
à l’instant du contrôle, pas l’exactitude des scores affichés.

Un conteneur running peut être starting, healthy ou unhealthy. Pendant la
reprise de Result, healthz restait à 200 alors que readyz était à 503.
Le passage unhealthy ne déclenche pas automatiquement un redémarrage avec
on-failure : cette politique exige une sortie non nulle du processus.
L’erreur métier fatale et l’état de sonde sont deux mécanismes distincts.

### 24.7. Laboratoire réutilisé et premières preuves

Le LAB Worker existant a été réutilisé : projet indépendant, réseau dédié,
volumes Redis/PostgreSQL indépendants, override redéfinissant leurs noms
physiques et contrôle des montages réels. Le cluster
`7714724326373240870` et les huit votes synthétiques de la phase Worker
ont été vérifiés avant ajout de Result. Le principal gardait ses trois votes.
Un nom de projet seul ne suffit toujours pas si `name:` fixe les volumes.

Result a été lancé seul dans le LAB, sans reconstruction ni relance des
dépendances, avec les options `--no-build --no-deps --wait`. Durée totale :
**5,915 s**, quatre services LAB healthy (Redis, PostgreSQL, Worker, Result).
La publication 8082 était alors celle du LAB ; elle ne pouvait pas encore
être utilisée simultanément par le principal.

La base LAB contenait A2/B2/C2/D2, total huit, et la file était vide.
Le navigateur affichait huit votes et 25 % par option. Comme l’interface
initialise aussi ses pourcentages à 25 % sans scores, cette seule répartition
équilibrée ne suffisait pas à prouver la réception des données ; les tests
protocolaires puis les modifications asymétriques ont complété la preuve.

La consommation observée de Result était 45,36 Mio sur 256 Mio (17,72 %),
CPU 0,35 %, 11 tâches/threads, RestartCount 0 et OOMKilled false.
La limite cgroup était 268 435 456 octets et les événements mémoire étaient
à zéro. Ces mesures n’incluent pas les autres services ni un test de charge.

### 24.8. Engine.IO, Socket.IO, INSERT et UPSERT

En 19.8, un client de diagnostic a effectué un handshake **Engine.IO v4**
via `transport=polling`. Le paquet d’ouverture proposait une mise à niveau
vers WebSocket et indiquait :

| Paramètre | Valeur observée |
|---|---:|
| pingInterval | 25 000 ms |
| pingTimeout | 20 000 ms |
| maxPayload | 1 000 000 octets |

La connexion au namespace Socket.IO a réussi ; le client a reçu `message`
contenant `Welcome!`, puis quatre événements `scores` contenant la chaîne
JSON A2/B2/C2/D2. Aucun identifiant de session Engine.IO n’est conservé ici.
Les délais ping concernent le heartbeat de la session, pas la fréquence
des requêtes SQL. Une proposition d’upgrade n’est pas une capture WebSocket.

Tests synthétiques effectués sur ce même LAB :

| Étape | Votes SQL | File finale | Conclusion |
|---|---|---:|---|
| Référence | A2/B2/C2/D2, total 8 | 0 | Données avant essai vérifiées |
| Nouveau `lab-result-001`, choix a | A3/B2/C2/D2, total 9 | 0 | Message Redis consommé et INSERT Worker |
| Même identifiant, choix c | A2/B2/C3/D2, total 9 | 0 | UPSERT Worker, aucun doublon de ligne |

Les identifiants `lab-*` sont synthétiques. Le principal est resté inchangé,
avec trois votes et aucun de ces identifiants LAB. Worker est l’auteur des
écritures ; Result les lit seulement. L’UPSERT repose sur la PK id, INSERT
pour un nouvel id puis ON CONFLICT DO UPDATE avec EXCLUDED.vote si id existe.
Il ne garantit toujours pas une livraison exactly-once des événements.

La capture ultérieure du LAB avec neuf votes affichait A22/B22/C33/D23 %,
conforme à la méthode d’arrondi du frontend. En revanche, les événements
`scores` bruts après les mutations n’ont pas été fournis à cette étape.
La preuve brute disponible porte sur huit votes ; ne pas la présenter
comme une capture des scores à neuf ou dix votes. La validation navigateur
principale de 19.14–19.15 apporte ensuite la preuve d’actualisation métier.

### 24.9. Panne PostgreSQL et reprise Result/Worker

#### Arrêt contrôlé et attente Result (19.10)

Avant la panne, le LAB comportait neuf votes, file vide, Result healthy
RestartCount 0 et Worker healthy RestartCount 1 (essai antérieur).
PostgreSQL a été arrêté proprement en 0,350 s, code de sortie zéro.
Result a redémarré une fois ; **l’erreur initiale exacte n’a pas été capturée**.
Son code quitte sur erreur de connexion établie ou d’agrégation ; les logs
après redémarrage montraient des tentatives `ENOTFOUND postgres` pendant
l’indisponibilité. Ne pas transformer ce diagnostic observé en une erreur
d’authentification supposée.

| Phase du relevé LAB | Result | HTTP /healthz | HTTP /readyz | RestartCount |
|---|---|---:|---:|---:|
| Avant panne | healthy | 200 | 200 | 0 |
| Sept mesures pendant reprise | starting puis unhealthy | 200 | 503 | 1 stable |
| Après retour PostgreSQL | healthy | 200 | 200 | 1 stable |

Le FailingStreak est passé par 2, 3, 4, puis unhealthy à 5 et jusqu’à 8.
Result restait un processus vivant dans ses tentatives initiales de
connexion. OOMKilled était false. La page navigateur conservait ses anciens
résultats et ne présentait pas d’indicateur de fraîcheur visible : un écran
encore affiché ne prouve donc pas que la connexion métier est opérationnelle.

PostgreSQL a été rétabli en 5,851 s. Result a journalisé `Connected to db`
puis est redevenu healthy **sans relance manuelle** ; sept mesures suivantes
ont confirmé HTTP 200/200, RestartCount 1 et absence d’OOM. Le cluster,
les neuf votes et le choix c du vote synthétique étaient conservés.

#### Worker resté unhealthy et récupération (19.12)

Worker était encore vivant mais non prêt après le retour de PostgreSQL :
healthz 200, readyz 503, FailingStreak 49, RestartCount 1. La session SQL
Worker n’était plus visible dans le contrôle effectué. Cela est cohérent
avec sa connexion JDBC existante invalide ; il ne crée pas automatiquement
une nouvelle connexion métier tant qu’il reste dans l’attente Redis.

Un nouveau message synthétique c a été injecté après contrôle de la file
vide. Les logs ont montré un premier traitement, puis
`PSQLException: This connection has been closed` dans prepareStatement/
updateVote, un redémarrage Java, les reconnexions Redis/PostgreSQL et un
second traitement du même id. Le code et les logs sont cohérents avec une
remise en file LPUSH, mais **l’état intermédiaire LLEN=1 n’a pas été capturé**
pour cette expérience, contrairement au laboratoire Worker 18.8.

Après reprise : Worker healthy, RestartCount 2, OOMKilled false, file vide ;
SQL A2/B2/C4/D2, total dix et une seule ligne pour l’id de récupération.
Les quatre services LAB étaient healthy, Result readyz 200, principal
inchangé. Cette expérience valide la récupération dans ce scénario précis,
sans prouver exactly-once ou un comportement sûr pour tout crash.
L’événement `scores` brut à dix votes et sa capture navigateur après reprise
n’ont pas été fournis : cette preuve reste explicitement absente.

### 24.10. Déploiement principal et état des ressources

Pour libérer le port 8082, **seul Result LAB** a été arrêté, sans suppression
des volumes ni arrêt des trois autres services LAB. L’arrêt a pris 10,368 s,
code **137**, `OOMKilled=false` et StopSignal vide. Un SIGKILL après délai
Docker est probable, mais la cause exacte n’est pas démontrée. Un arrêt
gracieux de Result n’est donc pas revendiqué ; le problème ne doit pas être
masqué par une attribution automatique à la mémoire.

Après contrôle de la libération du port et de la référence principale
(A1/B1/C1, total trois, file vide), Result a été lancé seul :

```bash
docker compose up -d --no-build --no-deps --wait --wait-timeout 60 result
```

Cette commande documente le déploiement volontaire ; elle n’est pas rejouée
par la rédaction. Durée observée : **5,943 s**, Result healthy, cinq services
principaux healthy. Les identifiants des quatre conteneurs précédents étaient
inchangés. Logs : serveur port 80, connexion base réussie ; interface,
healthz et readyz HTTP 200.

| Instantané principal à l’intégration Result | Mémoire | CPU |
|---|---:|---:|
| Poll | 24,5 Mio | 0,05 % |
| PostgreSQL | 20,45 Mio | 0,09 % |
| Redis | 3,676 Mio | 0 % |
| Result | 22,82 Mio | 0,33 % |
| Worker | 43,61 Mio | 4,18 % |
| Somme mémoire des cinq conteneurs | 115,056 Mio | — |

Result représentait 8,91 % de ses 256 Mio, Worker 17,04 % de ses 256 Mio.
Result : compte node, limite 268 435 456 octets, on-failure:5,
RestartCount 0 et OOMKilled false. Hôte : 7,6 Gio RAM, environ 1,8 Gio
disponibles, swap environ 3,2/4 Gio avec 848 Mio libres dans le relevé.
Ces valeurs sont arrondies et proviennent d’un instantané ; les autres LAB
et processus hôte sont exclus de la somme des cinq conteneurs. Elles ne
constituent pas un benchmark ni une comparaison causale avec les mesures Worker.

### 24.11. Validation métier finale et défaut d’arrondi

Le test de bout en bout principal a utilisé une session navigateur privée,
sans publier l’identifiant réel de votant :

1. Référence SQL A1/B1/C1, total trois, file vide.
2. Nouveau vote SaltStack `d` : Worker a traité le message ; navigateur Result
   à quatre votes, 25 % par option.
3. Changement du **même** votant vers Puppet `c` : second traitement Worker ;
   navigateur à quatre votes, A25/B25/C50/D0 %.
4. L’utilisateur a confirmé l’actualisation automatique sans rechargement.
5. Le contrôle final 19.15 depuis la racine du dépôt a confirmé SQL par
   connexion TCP authentifiée `popeye_result`, file vide, cinq états healthy,
   readiness Poll et Result, et configuration Compose valide.

| Résultat SQL final | Votes |
|---|---:|
| a | 1 |
| b | 1 |
| c | 2 |
| d | 0 (aucune ligne de groupe d) |
| Total | 4 |

Le premier choix crée une quatrième ligne ; le second la modifie par UPSERT.
L’affichage final correspond à SQL, sans doublon et sans exposer de données
individuelles. Cela achève la **première validation fonctionnelle des cinq
services**, distincte de la validation complète de livraison.

Des contrôles intermédiaires avaient échoué dans un nouveau terminal situé
dans HOME, avec une fonction Bash de séance absente. Ils n’établissaient
pas une panne applicative. Le retour dans le dépôt et l’emploi de commandes
psql directes ont fourni les preuves finales sans nouveau vote et sans
modification applicative.

#### Arrondi connu du frontend

Le code arrondit A, B et C à l’entier, puis calcule D par
`100 - A - B - C`. Pour trois voix A1/B1/C1, il affiche A33/B33/C33/**D1 %**,
alors que SaltStack n’a aucun vote. Pour certains comptes, le résidu peut
même être négatif ; c’est une possibilité déduite du calcul, pas un résultat
négatif observé dans les expériences. Sans vote, le code affiche 25 % chacun
et « No votes yet » : ce pourcentage est un état visuel par défaut, pas
quatre groupes SQL contenant des votes.

Le tableau LAB neuf votes A22/B22/C33/D23 % découle du même résidu.
Ce défaut de représentation est documenté sans modifier le frontend fourni.
La validation finale à quatre votes A1/B1/C2 donne des pourcentages exacts
et ne prouve donc pas que le défaut d’arrondi est corrigé.

### 24.12. Exploitation et diagnostics sans secrets

Depuis la racine du dépôt, après configuration locale décrite en section 13 :

```bash
docker compose config --quiet
docker compose ps -a
docker compose exec -T result id
docker compose exec -T result cat /proc/1/cmdline
docker compose exec -T result cat /sys/fs/cgroup/memory.max
docker compose exec -T result cat /sys/fs/cgroup/memory.current
docker compose exec -T result cat /sys/fs/cgroup/memory.events
docker stats --no-stream
curl -fsS http://127.0.0.1:8082/healthz
curl -fsS http://127.0.0.1:8082/readyz
```

Le curl de ces deux dernières commandes est **celui de l’hôte**, pas une
dépendance requise dans l’image. `/proc/1/cmdline` sépare les arguments par
NUL. Pour la sonde interne exacte et un diagnostic V8 distinct du serveur :

```bash
docker compose exec -T result node -e "fetch('http://127.0.0.1:80/readyz',{signal:AbortSignal.timeout(3000)}).then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
docker compose exec -T result node -e "console.log(require('node:v8').getHeapStatistics().heap_size_limit); console.log(process.memoryUsage())"
docker inspect "$(docker compose ps -a -q result)" \
  --format 'Status={{.State.Status}} Exit={{.State.ExitCode}} OOM={{.State.OOMKilled}} Restarts={{.RestartCount}}'
docker inspect "$(docker compose ps -a -q result)" \
  --format 'Memory={{.HostConfig.Memory}} Restart={{json .HostConfig.RestartPolicy}}'
docker inspect "$(docker compose ps -q result)" --format '{{json .State.Health}}'
docker compose logs --tail 50 result
```

La commande V8 crée un **nouveau processus** dans le conteneur ; elle ne
mesure pas directement le heap vivant du serveur PID 1. Les nombres doivent
être interprétés selon ce contexte. Les champs inspectés évitent de sortir
tout l’environnement. Les logs Result peuvent contenir des détails de
connexion en cas d’erreur : ne pas les publier sans revue et masquage.

Pour vérifier l’agrégation avec les variables du compte Result déjà présentes
dans le service PostgreSQL, sans afficher le secret :

```bash
docker compose exec -T postgres sh -c '
  PGPASSWORD="$POSTGRES_RESULT_PASSWORD" psql -X -w \
    -h postgres -U "$POSTGRES_RESULT_USER" -d "$POSTGRES_DB" \
    -v ON_ERROR_STOP=1 \
    -c "SELECT current_user; SELECT vote, COUNT(*) AS total FROM public.votes GROUP BY vote ORDER BY vote;"
'
docker compose exec -T redis redis-cli LLEN votes
```

Dans une session d’administration autorisée, la requête suivante contrôle
les identités connectées sans sortir de vérificateur de mot de passe :

```sql
SELECT usename, application_name, client_addr, state,
       wait_event_type, wait_event
FROM pg_stat_activity
WHERE usename IN ('popeye_worker', 'popeye_result');
```

Les commandes doivent viser le bon projet ; pour le LAB, reprendre les
options -p/-f et l’override connus. Ne pas réutiliser un nom de volume fixe
sans vérifier les montages. Une liste Redis vide ne démontre pas à elle
seule la réussite SQL : croiser SQL, logs masqués, état de santé et affichage.
Ne pas afficher les identifiants réels des votants, les SID Engine.IO, .env,
une configuration résolue complète ou les vérificateurs SCRAM.

### 24.13. Limites et suites à valider

- La preuve protocolaire brute porte sur Engine.IO/Socket.IO **polling**,
  aux huit votes initiaux ; aucune capture de WebSocket effective ni de scores
  bruts à dix votes n’est disponible. Le client fourni force polling.
- L’actualisation navigateur finale est confirmée, mais aucun indicateur de
  fraîcheur ne signale la conservation d’anciens scores pendant une panne.
- L’arrondi D par résidu peut afficher une valeur sans vote ; aucun correctif
  applicatif n’est apporté dans cette consolidation.
- Result LAB s’est arrêté avec code 137 sans OOM ; l’arrêt gracieux et la
  gestion des signaux du code restent à investiguer.
- La récupération PostgreSQL/Worker est démontrée pour l’arrêt contrôlé décrit,
  pas pour toute panne brutale ni une livraison exactly-once (voir 23.10).
- La page dépend du chargement externe d’AngularJS 1.4.5 depuis un CDN ;
  l’autonomie hors ligne et l’audit de ses dépendances ne sont pas validés.
- Les libellés Result sont fixes et le CORS HTTP est permissif dans le code ;
  ces constats doivent entrer dans l’audit final selon le périmètre retenu.
- Limites mémoire et mesures RSS restent ponctuelles ; charge, concurrence,
  saturation et épuisement des reprises automatiques ne sont pas couverts.
- La publication est limitée au loopback. Isolation réseau avancée, politique
  TLS et gestion de secrets de production restent des améliorations futures.
- Reconstruction globale finale sans cache, déploiement complet vierge,
  sauvegarde externe/restauration de reprise, revue et livraison restent à valider.

### 24.14. Références de vérification Result

- Sources locales : [`server.js`](result/server.js),
  [`app.js`](result/views/app.js), [`index.html`](result/views/index.html),
  [`package.json`](result/package.json), [`package-lock.json`](result/package-lock.json),
  [`Dockerfile`](result/Dockerfile), [`.dockerignore`](result/.dockerignore),
  [`compose.yaml`](compose.yaml).
- Documentation de référence : [Node.js](https://nodejs.org/docs/latest-v24.x/api/),
  [V8 dans Node.js](https://nodejs.org/docs/latest-v24.x/api/v8.html),
  [npm ci](https://docs.npmjs.com/cli/v11/commands/npm-ci),
  [Socket.IO](https://socket.io/docs/v4/),
  [protocole Engine.IO](https://socket.io/docs/v4/engine-io-protocol/),
  [node-postgres](https://node-postgres.com/).

Ces liens servent à approfondir les mécanismes ; les résultats datés
propres au projet proviennent des fichiers et du cahier, sans nouvelle
expérience prétendue pendant la consolidation.

**POPEYE — Epitech — 2026 — README V3 — cinq services intégrés**
