
# 🐳 POPEYE

> Conteneurisation et orchestration d'une application de vote distribuée.

- **Formation :** Epitech — Pre-MSc Informatique
- **Module :** T-DOP-501
- **Dépôt :** T-DOP-501-REN-5-1-popeye-5
- **Dernière mise à jour :** 2 décembre 2026 — README V3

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

Compose déploie Poll, Redis et PostgreSQL. Les laboratoires PostgreSQL
et la migration des rôles du cluster principal sont validés jusqu’à la
section 17.48 du journal Notion. Worker et Result ne sont pas encore
intégrés dans Compose ; le parcours complet du vote reste à valider.

Les résultats ci-dessous sont ceux consignés les 1er et 2 décembre 2026,
rapprochés des fichiers de `feature/postgresql`. Ils ne constituent pas
une nouvelle exécution des expériences lors de cette consolidation.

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

Le fichier `compose.yaml` définit actuellement les trois services
`redis`, `poll` et `postgres`.

Les dépendances locales, caches et artefacts de compilation
ne doivent pas être versionnés.

---

## 5. Prérequis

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

La branche de travail de cette consolidation est `feature/postgresql`,
créée depuis `develop` après la fusion de la PR 2 (`ad23c37`).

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
# Stage 1 - Build
FROM maven:3.9-eclipse-temurin-25 AS builder

WORKDIR /app

COPY pom.xml .

RUN mvn dependency:go-offline

COPY src/ ./src/

RUN mvn package

# Stage 2 - Runtime
FROM eclipse-temurin:25-jre

WORKDIR /app

RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 \
    --gid appgroup --no-create-home appuser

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
| `groupadd` / `useradd` | Crée le compte applicatif |
| `COPY --from=builder` | Transfère uniquement le JAR produit |
| `USER appuser` | Exécute Worker sans privilèges root |
| `EXPOSE 80` | Documente le port de supervision |
| `CMD java -jar` | Démarre l'application Java |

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

Ce comportement devra être confirmé lors du démarrage
réel des services sous Docker Compose.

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
Result reste à intégrer ; Redis et PostgreSQL ne publient aucun port hôte.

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
- [x] Démarrage réel non-root de Poll ; Worker et Result restent à valider en service.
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

Les sondes Compose de Redis, Poll et PostgreSQL sont configurées ;
celles des véritables applications Worker et Result restent à intégrer.

---

## 15. Orchestration Docker Compose

**Statut : Poll, Redis et PostgreSQL validés dans le périmètre documenté.**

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
- [ ] Intégrer Worker.
- [ ] Intégrer Result.
- [ ] Valider les cinq services ensemble.
- [ ] Réaliser les tests de bout en bout.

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

Statut : trois services déployés. Configuration reproduite depuis `compose.yaml` :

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
      REDIS_HOST: redis
      REDIS_PASSWORD: ${REDIS_PASSWORD:?REDIS_PASSWORD is required}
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
# VOLUMES — Persistance des données
# ==========================================

volumes:
  redis_data:
    name: popeye_redis_data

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
| build.context | Contexte de construction dédié à Poll |
| 127.0.0.1:8081:80 | Accès local à l'interface de vote |
| service_healthy | Attente de la disponibilité de Redis |
| urllib.request | Sonde HTTP sans dépendance supplémentaire |
| Variables obligatoires | Refus du déploiement si le secret est absent |

### 15.7. Réseau Docker

Le réseau bridge popeye_default est automatiquement créé
par Docker Compose.

Les services utilisent leurs noms DNS internes pour communiquer.

Poll accède à Redis via redis:6379.

Redis ne possède aucun port publié sur la machine hôte.

### 15.8. Déploiement

Après préparation du fichier .env :

```bash
docker compose config --quiet
docker compose up -d --build --wait --wait-timeout 90
docker compose ps -a
```

Interface Poll : http://127.0.0.1:8081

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

### 15.15. Limites des expériences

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
| Démarrage des cinq services | À réaliser |
| Tests de bout en bout | À réaliser |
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

### 16.3. Validation globale restant à réaliser

Poll → Redis et les endpoints Poll sont déjà validés. Cette liste vise
leur vérification dans la future stack complète avec Worker et Result.

- [ ] Démarrer les cinq services.
- [ ] Vérifier leur état.
- [ ] Vérifier les endpoints `/healthz`.
- [ ] Vérifier les endpoints `/readyz`.
- [ ] Accéder à l'interface Poll.
- [ ] Envoyer un vote.
- [ ] Vérifier sa transmission à Redis.
- [ ] Vérifier son traitement par Worker.
- [ ] Vérifier son enregistrement dans PostgreSQL.
- [ ] Vérifier son affichage dans Result.
- [ ] Vérifier la modification d'un vote existant.
- [ ] Vérifier la persistance après redémarrage.
- [ ] Vérifier le redéploiement sans cache.

### 16.4. Critères de validation finale

Le projet sera considéré comme fonctionnel lorsque
les cinq services pourront être déployés localement
avec Docker Compose et qu'un vote effectué depuis Poll
sera correctement enregistré puis affiché dans Result.

La construction sans cache devra également être validée.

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

```bash
docker image inspect popeye-worker:1.0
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
- [ ] Validation depuis les véritables applications Worker et Result.

### Phase 5 — Worker

- [ ] Intégration dans Compose.
- [ ] Connexion Redis.
- [ ] Connexion PostgreSQL.
- [ ] Traitement des votes.
- [ ] Healthcheck.

### Phase 6 — Result

- [ ] Intégration dans Compose.
- [ ] Connexion PostgreSQL.
- [ ] Publication de l'interface web.
- [ ] Healthcheck.
- [ ] Validation des résultats.

### Phase 7 — Validation finale

- [ ] Tests de bout en bout.
- [ ] Audit de sécurité.
- [ ] Validation des secrets.
- [ ] Construction complète sans cache.
- [ ] Déploiement sur un environnement vierge.
- [ ] Documentation finale.
- [ ] Préparation de la soutenance.
- [ ] Fusion dans main.

---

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

Cette consolidation croise les fichiers du dépôt sur `feature/postgresql`
avec le [cahier de laboratoire Notion](https://app.notion.com/p/4287c14284a1817b9b58e3957c2354c9?pvs=204),
jusqu’à **17.48 incluse**, au 2 décembre 2026. Le
[guide Notion 0.0.6](https://app.notion.com/p/4137c14284a181a09047fa5e539926ff?pvs=204)
a été consulté avant le cahier. Les sections antérieures du journal
décrivent des états intermédiaires ; 17.48 fait foi pour la clôture du laboratoire.

| Périmètre | État attesté |
|---|---|
| Compose principal | Poll, Redis, PostgreSQL healthy lors des contrôles |
| PostgreSQL | 18.7 sur Alpine 3.24.4 lors de l’inspection ; tag `18-alpine` flottant |
| Stockage | `popeye_postgres_data`, monté RW sur `/var/lib/postgresql` |
| Cluster principal | Identifiant système `7714634944212111398` conservé |
| Donnée témoin principale | `lab-persistence-001`, vote `b` |
| Comptes | Admin `popeye`, `popeye_worker`, `popeye_result`, LOGIN et SCRAM |
| Réseau | TCP avec SCRAM ; TLS désactivé ; aucun port PostgreSQL publié |
| Applications restantes | Worker et Result absents du Compose actuel |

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

Pour la future intégration Compose, transmettre à chaque application les
noms **attendus par son code** : Worker doit recevoir `POSTGRES_USER` et
`POSTGRES_PASSWORD` alimentés par les variables Worker ; Result doit recevoir
ces mêmes noms alimentés par les variables Result. Ajouter uniquement
`POSTGRES_WORKER_USER` à Worker ne suffirait pas. Les connexions réelles des
applications avec cette configuration restent à tester.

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
volumes ou laboratoires n’a été effectué. La ligne fictive principale doit
faire l’objet d’un nettoyage ciblé avant les futurs tests métier.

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

- Intégrer Worker et Result dans Compose avec leurs propres identités et
  secrets, leurs dépendances de santé et leur supervision.
- Tester navigateur → Poll → Redis → Worker → PostgreSQL → Result, ainsi
  que modification du vote et reprise des dépendances.
- Tester les comptes depuis les vrais conteneurs applicatifs ; les essais
  SQL actuels utilisaient notamment le client psql du conteneur PostgreSQL.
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
   qui dépendent encore de Worker et Result.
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

**POPEYE — Epitech — 2026 — README V3**
