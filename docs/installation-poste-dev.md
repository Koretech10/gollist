# Installation du poste de développement

Ce guide part d’un poste **vierge** et installe, dans l’ordre, tout ce qu’il faut pour développer Gollist : le serveur (dans des conteneurs Docker), l’application Android et la PWA.

- **Systèmes couverts** : Debian, Ubuntu et leurs dérivés (Zorin OS, Linux Mint…), sur processeur x86-64. Sur une autre distribution, chaque section renvoie à la documentation officielle de l’outil.
- **Supposés présents** : un shell `bash`, `git` (pour cloner le dépôt) et un compte qui peut utiliser `sudo`.
- **Ce qui ne s’installe pas sur le poste** : PHP, Composer et PostgreSQL. Ils tournent dans les conteneurs Docker du projet.

Les commandes sont à lancer dans un terminal, dans l’ordre des sections. Trois sections ajoutent votre compte à un groupe système (`docker`, `kvm`, `plugdev`) : un groupe n’est pris en compte que par les programmes lancés après lui. Une simple déconnexion ne suffit pas toujours : sous GNOME, les terminaux peuvent garder les anciens groupes. **Redémarrez le poste** une fois, à la fin de la section 8, avant les vérifications.

À tout moment, depuis le dossier du dépôt, le diagnostic indique ce qui manque encore et la section à suivre. Il n’installe rien et se lance sans `make`, qui peut lui-même manquer au début :

```bash
bash scripts/doctor.sh
```

Sommaire :

1. [Outils de base](#1-outils-de-base)
2. [Docker Engine et Compose](#2-docker-engine-et-compose)
3. [Android Studio](#3-android-studio)
4. [SDK Android](#4-sdk-android)
5. [Flutter](#5-flutter)
6. [Google Chrome ou Chromium](#6-google-chrome-ou-chromium)
7. [KVM, pour l’émulateur Android](#7-kvm-pour-lémulateur-android)
8. [Règles udev, pour un téléphone en USB](#8-règles-udev-pour-un-téléphone-en-usb)
9. [Créer un émulateur Android](#9-créer-un-émulateur-android)
10. [Activer le débogage USB sur un téléphone](#10-activer-le-débogage-usb-sur-un-téléphone)
11. [Vérification finale](#11-vérification-finale)
12. [Démarrer le serveur](#12-démarrer-le-serveur)
13. [Ouvrir le dépôt dans les éditeurs](#13-ouvrir-le-dépôt-dans-les-éditeurs)

---

## 1. Outils de base

`make` lance les commandes du dépôt, `curl` télécharge, `unzip` et `xz-utils` décompressent les archives. `zip` et `libglu1-mesa` sont demandés par Flutter.

```bash
sudo apt update
sudo apt install make curl unzip xz-utils zip libglu1-mesa
```

Vérification :

```bash
make --version && curl --version && unzip -v && xz --version
```

Chaque commande affiche sa version, sans erreur.

---

## 2. Docker Engine et Compose

Docker fait tourner le serveur : PHP, Caddy et Mercure (conteneur FrankenPHP), et PostgreSQL. Il faut **Docker Engine** avec le **plugin Compose en version 2.24 ou plus**. Docker Desktop n’est pas nécessaire.

Documentation officielle : [Ubuntu](https://docs.docker.com/engine/install/ubuntu/), [Debian](https://docs.docker.com/engine/install/debian/), [autres systèmes](https://docs.docker.com/engine/install/).

### 2.1 Retirer les paquets en conflit

Les paquets Docker fournis par la distribution (`docker.io`…) entrent en conflit avec ceux de Docker. Sur un poste vierge, `apt` indique simplement qu’aucun n’est installé.

```bash
sudo apt remove $(dpkg --get-selections docker.io docker-compose docker-compose-v2 docker-doc docker-buildx podman-docker containerd runc | cut -f1)
```

### 2.2 Ajouter le dépôt de Docker

Clé de signature du dépôt :

```bash
sudo apt update
sudo apt install ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
```

Puis, selon le système, **un seul** des deux blocs suivants.

**Ubuntu et ses dérivés (Zorin OS, Linux Mint…)** : le nom de code de la version d’Ubuntu sous-jacente est lu dans `UBUNTU_CODENAME`. Docker ne prend officiellement en charge que l’Ubuntu d’origine, mais le dépôt fonctionne sur les dérivés.

```bash
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
```

**Debian** :

```bash
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
```

### 2.3 Installer Docker

```bash
sudo apt update
sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

Docker démarre aussitôt, puis à chaque démarrage du poste.

### 2.4 Utiliser Docker sans `sudo`

Les commandes du dépôt lancent `docker` sans `sudo`. Ajoutez votre compte au groupe `docker` (le paquet a créé ce groupe) :

```bash
sudo usermod -aG docker $USER
```

Le groupe `docker` donne des droits équivalents à ceux de `root` sur le poste : ne l’accordez qu’à votre propre compte.

Pour l’utiliser tout de suite dans le terminal courant, sans attendre le redémarrage :

```bash
newgrp docker
```

### 2.5 Vérification

```bash
docker run --rm hello-world
docker compose version
```

La première commande affiche « Hello from Docker! », sans `sudo` et sans erreur de permission. La seconde affiche une version **2.24 ou plus**.

Si une commande lancée plus tôt avec `sudo` a laissé un dossier `~/.docker` appartenant à `root`, Docker affiche une erreur de permission sur ce dossier. Pour la corriger :

```bash
sudo chown "$USER":"$USER" "$HOME/.docker" -R
sudo chmod g+rwx "$HOME/.docker" -R
```

---

## 3. Android Studio

Android Studio installe et met à jour le SDK Android, crée les émulateurs, et fournit un JDK que Flutter utilise pour compiler l’application Android.

Documentation officielle : [installer Android Studio](https://developer.android.com/studio/install).

La documentation d’Android demande aussi d’installer des bibliothèques 32 bits (`libc6:i386`…) : c’est inutile, les outils actuels du SDK sont tous en 64 bits.

### 3.1 Télécharger et décompresser

1. Téléchargez l’archive Linux (`android-studio-…-linux.tar.gz`) depuis [developer.android.com/studio](https://developer.android.com/studio).
2. Décompressez-la dans votre dossier personnel. Android Studio peut ainsi se mettre à jour lui-même, sans `sudo` :

    ```bash
    tar -xzf ~/Téléchargements/android-studio-*-linux.tar.gz -C ~
    ```

    Adaptez `~/Téléchargements` si votre navigateur enregistre ailleurs (`~/Downloads` sur un système en anglais). L’archive crée le dossier `~/android-studio`.

### 3.2 Premier lancement

```bash
~/android-studio/bin/studio
```

1. À la question sur l’envoi de statistiques d’utilisation à Google, répondez **Don’t send**.
2. Choisissez l’installation **Standard**. L’assistant télécharge le SDK Android dans `~/Android/Sdk`, avec une plateforme Android récente, les `platform-tools` et l’émulateur.
3. Acceptez les licences proposées, puis attendez la fin des téléchargements.

Pour retrouver Android Studio dans le menu des applications : **Tools > Create Desktop Entry**, depuis un projet ouvert.

---

## 4. SDK Android

L’assistant du premier lancement n’installe pas tout ce que demande Flutter. Les composants manquants s’ajoutent dans le gestionnaire du SDK.

Documentation officielle : [configurer Android pour Flutter](https://docs.flutter.dev/platform-integration/android/setup).

### 4.1 Composants

Dans Android Studio : écran d’accueil, **More Actions > SDK Manager** (ou, depuis un projet, **Tools > SDK Manager**).

1. Onglet **SDK Platforms** : cochez la plateforme la plus récente (API 36 ou plus).
2. Onglet **SDK Tools**, cochez :
    - **Android SDK Build-Tools** ;
    - **Android SDK Command-line Tools (latest)** ;
    - **Android Emulator** ;
    - **Android SDK Platform-Tools** ;
    - **CMake** ;
    - **NDK (Side by side)**.
3. Cliquez sur **Apply** et acceptez les licences.

### 4.2 Variables d’environnement

Ajoutez à la fin de `~/.profile` l’emplacement du SDK et ses outils (`adb`, `sdkmanager`, `emulator`) :

```bash
cat >> ~/.profile <<'EOF'

# SDK Android
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/emulator:$PATH"
EOF
source ~/.profile
```

Les variables vont dans `~/.profile`, et non dans `~/.bashrc` : `~/.profile` est lu à l’ouverture de la session graphique, donc par toutes les applications, alors que `~/.bashrc` n’est lu que par les terminaux. Avec `~/.bashrc`, un IDE lancé depuis le menu du bureau ne trouverait ni le SDK ni Flutter, et le hook pre-commit échouerait sur un commit fait depuis l’IDE (`dart: not found`).

`source ~/.profile` n’applique les variables qu’au terminal courant. Pour les autres applications, **déconnectez-vous puis reconnectez-vous** une fois, après avoir aussi installé Flutter (section 5).

### 4.3 Vérification

```bash
adb --version
ls "$ANDROID_HOME"
```

`adb` affiche sa version ; le dossier du SDK contient au moins `build-tools`, `cmdline-tools`, `emulator`, `licenses`, `platforms` et `platform-tools`. L’acceptation des licences est vérifiée à la section suivante.

---

## 5. Flutter

Flutter produit l’application Android et la PWA à partir du même code. On utilise le **canal stable**.

Documentation officielle : [installer Flutter manuellement](https://docs.flutter.dev/install/manual).

### 5.1 Installer le SDK

1. Sur la page [installer Flutter manuellement](https://docs.flutter.dev/install/manual), téléchargez l’archive de la dernière version stable pour Linux (`flutter_linux_…-stable.tar.xz`).
2. Décompressez-la dans `~/flutter-sdk`. L’archive contient un dossier `flutter/` : `--strip-components=1` place directement son contenu dans `~/flutter-sdk`.

    ```bash
    mkdir -p ~/flutter-sdk
    tar -xf ~/Téléchargements/flutter_linux_*-stable.tar.xz -C ~/flutter-sdk --strip-components=1
    ```

    Adaptez `~/Téléchargements` si votre navigateur enregistre ailleurs (`~/Downloads` sur un système en anglais).

Ajoutez-le au `PATH` :

```bash
cat >> ~/.profile <<'EOF'

# Flutter
export PATH="$HOME/flutter-sdk/bin:$PATH"
EOF
source ~/.profile
```

Comme pour le SDK Android (section 4.2), déconnectez-vous puis reconnectez-vous pour que les applications du bureau, dont l’IDE, trouvent Flutter.

### 5.2 Désactiver les statistiques d’utilisation et le bureau Linux

Flutter et Dart envoient par défaut des statistiques d’utilisation à Google. Le projet n’envoie aucune donnée à un service tiers : désactivez-les.

```bash
flutter --disable-analytics
dart --disable-analytics
```

Le premier lancement de `flutter` télécharge le SDK Dart et quelques outils : il prend une minute.

Le projet ne vise pas le bureau Linux : désactivez cette cible, pour que `flutter doctor` ne réclame pas les outils de compilation qu’elle demande (`clang++`, `cmake`, `ninja`, `pkg-config`).

```bash
flutter config --no-enable-linux-desktop
```

### 5.3 Accepter les licences Android

```bash
flutter doctor --android-licenses
```

Selon la version des Command-line Tools :

- les anciennes versions affichent chaque licence restante : répondez `y` à chacune, jusqu’au message « All SDK package licenses accepted » ;
- les versions récentes remplacent `sdkmanager` par l’outil `android` et répondent « The --licenses option is no longer needed » : les licences acceptées dans Android Studio (sections 3 et 4) suffisent.

Dans les deux cas, `flutter doctor` vérifie ensuite qu’aucune licence ne manque.

### 5.4 Vérification

```bash
flutter --version
flutter doctor
```

`flutter --version` indique `channel stable`, et une version au moins égale à celle qu’exige le client (contrainte `flutter` de `client/pubspec.yaml`, vérifiée par `make doctor`) ; sinon, `flutter upgrade` la met à jour. Si `flutter doctor` ne trouve pas Android Studio, indiquez-lui son emplacement :

```bash
flutter config --android-studio-dir="$HOME/android-studio"
```

À ce stade, `flutter doctor` doit valider **Flutter** et **Android toolchain**. Les lignes **Chrome** et **Connected device** sont traitées aux sections suivantes.

---

## 6. Google Chrome ou Chromium

Flutter lance la PWA dans Chrome pendant le développement (`flutter run -d chrome`). Chrome ou Chromium conviennent.

**Google Chrome** (paquet officiel, qui ajoute aussi son dépôt pour les mises à jour) :

```bash
curl -fLO https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
sudo apt install ./google-chrome-stable_current_amd64.deb
rm google-chrome-stable_current_amd64.deb
```

**Ou Chromium** : Flutter ne le trouve pas tout seul, il faut lui indiquer son emplacement par la variable `CHROME_EXECUTABLE`.

- Ubuntu et dérivés (Chromium n’y existe qu’en snap) :

  ```bash
  sudo snap install chromium
  echo 'export CHROME_EXECUTABLE=/snap/bin/chromium' >> ~/.profile
  source ~/.profile
  ```

- Debian :

  ```bash
  sudo apt install chromium
  echo 'export CHROME_EXECUTABLE=/usr/bin/chromium' >> ~/.profile
  source ~/.profile
  ```

Vérification :

```bash
flutter devices
```

La liste contient « Chrome (web) ».

---

## 7. KVM, pour l’émulateur Android

Sans l’accélération matérielle KVM, l’émulateur Android est inutilisable. Elle demande un processeur avec la virtualisation (Intel VT-x ou AMD-V), activée dans le BIOS ou l’UEFI, et un accès en lecture et écriture à `/dev/kvm`.

Documentation officielle : [accélération de l’émulateur](https://developer.android.com/studio/run/emulator-acceleration#vm-linux).

### 7.1 Vérifier la virtualisation

```bash
sudo apt install cpu-checker
kvm-ok
```

Résultat attendu : « KVM acceleration can be used ». Si `kvm-ok` indique que la virtualisation est désactivée, activez-la dans le BIOS ou l’UEFI du poste (option « Intel Virtualization Technology », « VT-x », « SVM » ou « AMD-V » selon le constructeur), puis redémarrez.

### 7.2 Donner accès à `/dev/kvm`

```bash
sudo usermod -aG kvm $USER
```

Sur certains systèmes, la session graphique donne déjà accès à `/dev/kvm` sans ce groupe ; l’ajout reste utile pour lancer l’émulateur depuis une session SSH ou un autre compte.

### 7.3 Vérification

Après le redémarrage de la fin de la section 8 :

```bash
emulator -accel-check
```

Résultat attendu : une ligne « KVM (version …) is installed and usable ».

---

## 8. Règles udev, pour un téléphone en USB

Pour qu’`adb` voie un téléphone branché en USB sans `sudo`, le système a besoin de règles udev qui reconnaissent les appareils Android, et votre compte doit être dans le groupe `plugdev`.

Documentation officielle : [lancer une application sur un appareil](https://developer.android.com/studio/run/device#setting-up).

```bash
sudo apt install android-sdk-platform-tools-common
sudo usermod -aG plugdev $USER
```

Le paquet n’installe que les règles udev ; `adb` reste celui du SDK Android (section 4). La vérification se fait avec le téléphone, à la section 10.

**Redémarrez maintenant le poste**, pour que les groupes `docker`, `kvm` et `plugdev` soient pris en compte. Une déconnexion ne suffit pas toujours : sous GNOME, les terminaux peuvent garder les anciens groupes. Contrôle :

```bash
id -nG
```

La liste contient `docker`, `kvm` et `plugdev`.

---

## 9. Créer un émulateur Android

L’application vise **Android 10 (API 29) et plus**. Un émulateur récent sert au développement courant ; un second en API 29 permet de vérifier la version minimale.

Documentation officielle : [créer et gérer des appareils virtuels](https://developer.android.com/studio/run/managing-avds).

1. Dans Android Studio : écran d’accueil, **More Actions > Virtual Device Manager** (ou, depuis un projet, **View > Tool Windows > Device Manager**).
2. Cliquez sur **+**, puis **Create Virtual Device**.
3. Choisissez le modèle **Pixel 7a**, puis **Next**.
4. Dans l’onglet **Device**, choisissez une image système **x86_64** d’API 29 ou plus, téléchargez-la si besoin (icône de téléchargement).
5. Gardez les réglages proposés dans l’onglet **Additional settings** et cliquez sur **Finish**.
6. Démarrez l’émulateur avec le bouton ▶ du Device Manager.

Vérification, émulateur démarré :

```bash
flutter devices
```

La liste contient l’émulateur (`emulator-5554`, par exemple).

---

## 10. Activer le débogage USB sur un téléphone

Le téléphone doit fonctionner sous **Android 10 ou plus**. Les intitulés des menus varient selon les constructeurs.

Documentation officielle : [options pour les développeurs](https://developer.android.com/studio/debug/dev-options).

1. **Activer les options pour les développeurs** : **Paramètres > À propos du téléphone**, puis touchez **sept fois** la ligne **Numéro de build** (chez certains constructeurs, elle est dans un sous-menu comme **Informations sur le logiciel**). Le message « Vous êtes maintenant développeur ! » s’affiche.
2. **Activer le débogage USB** : **Paramètres > Système > Options pour les développeurs**, puis activez **Débogage USB**.
3. **Brancher le téléphone** au poste en USB. S’il demande le mode de connexion USB, choisissez **Transfert de fichiers**.
4. **Autoriser le poste** : une fenêtre « Autoriser le débogage USB ? » affiche l’empreinte de la clé du poste. Cochez **Toujours autoriser sur cet ordinateur**, puis **Autoriser**.

Vérification :

```bash
adb devices
```

Le téléphone apparaît avec l’état `device`. En cas de problème :

- `unauthorized` : l’autorisation n’a pas été acceptée sur le téléphone. Débranchez-le, rebranchez-le, et acceptez la fenêtre de l’étape 4.
- `no permissions` : les règles udev ou le groupe `plugdev` ne sont pas pris en compte. Vérifiez la section 8 et que vous avez redémarré le poste, puis débranchez et rebranchez le téléphone.
- Rien ne s’affiche : essayez un autre câble (certains ne font que charger) ou un autre port USB.

---

## 11. Vérification finale

Dans un nouveau terminal, après le redémarrage, depuis le dossier du dépôt :

```bash
make doctor
```

Le diagnostic se termine par « Tous les outils indispensables sont prêts. », puis par la sortie de `flutter doctor`. Vérifiez ensuite le fonctionnement réel des outils :

```bash
docker run --rm hello-world
docker compose version
flutter doctor
adb devices
```

- `hello-world` s’exécute sans `sudo` ;
- `docker compose version` affiche 2.24 ou plus ;
- `flutter doctor` valide **Flutter**, **Android toolchain**, **Chrome**, **Connected device** et **Network resources**, sans aucune erreur ;
- `adb devices` liste l’émulateur démarré et le téléphone branché, à l’état `device`.

Le poste est prêt.

---

## 12. Démarrer le serveur

Les ports 80 et 443 du poste doivent être libres : arrêtez tout serveur web local qui les occupe. Depuis le dossier du dépôt :

```bash
make up
```

Au premier lancement, la commande construit l’image du serveur et installe les dépendances PHP : comptez quelques minutes. Elle rend la main quand les conteneurs sont prêts et que la base est à jour de ses migrations. Vérification :

```bash
curl -k https://localhost/api/health
```

La réponse est `{"status":"ok"}`.

En développement, Caddy sert `https://localhost` avec un certificat qu’il émet lui-même et que le navigateur ne reconnaît pas (`curl -k` l’ignore de la même façon). Acceptez l’avertissement du navigateur pour ouvrir la documentation de l’API, `https://localhost/api/docs`.

`make down` arrête les conteneurs ; les données de la base sont conservées. `make help` liste les autres commandes.

Enfin, activez les hooks du dépôt : le premier vérifie le format et l’analyse statique de chaque commit avant de l’enregistrer, le second joue tous les tests avant chaque push :

```bash
make hooks
```

---

## 13. Ouvrir le dépôt dans les éditeurs

Deux éditeurs basés sur IntelliJ se partagent le dépôt : **Android Studio** pour le client Flutter et le reste du dépôt (`docs/`, `ops/`, `Makefile`…), **PhpStorm** pour le serveur Symfony. Chacun ouvre **son propre dossier** : deux éditeurs ouverts sur le même dossier écriraient dans le même `.idea/` et se disputeraient sa configuration. Les deux `.idea/` sont ignorés par Git.

| Éditeur | Dossier à ouvrir | Pourquoi |
|---|---|---|
| Android Studio | la racine du dépôt | Tout le dépôt sauf le PHP : client, documentation, exploitation |
| PhpStorm | `server/` | Racine du projet Symfony : `composer.json`, `bin/console` et la configuration de PHPUnit y sont trouvés sans réglage |

### 13.1 Android Studio : plugins Flutter et Dart

Sans eux, Android Studio ne reconnaît pas le code Dart et affiche « Dart SDK is not configured ».

1. **Settings > Plugins > Marketplace** : installez **Flutter**, qui installe aussi **Dart**, puis redémarrez Android Studio.
2. **Settings > Languages & Frameworks > Flutter** : *Flutter SDK path* = `~/flutter-sdk` (en entier, `/home/<vous>/flutter-sdk`).

### 13.2 Android Studio : ouvrir la racine du dépôt

1. **File > Open**, puis le dossier du dépôt.
2. **Settings > Languages & Frameworks > Dart** : cochez *Enable Dart support for the project*, indiquez le SDK `~/flutter-sdk/bin/cache/dart-sdk` (en entier), et cochez le module du projet dans la liste. L’analyse trouve seule `client/pubspec.yaml`.
3. Pour lancer l’application depuis l’éditeur : **Run > Edit Configurations > + > Flutter**, avec *Dart entrypoint* = `client/lib/main.dart` et *Additional run args* = `--dart-define-from-file=build/debug_defines.json`. Lancez d’abord `make client-run` une fois : la commande écrit ce fichier, qui fait accepter à l’application le certificat du serveur du poste, et relie l’appareil à ce serveur. Elle est à relancer après un redémarrage de l’appareil ou un `flutter clean`. L’adresse de l’instance à saisir dans l’application est `localhost`, sur l’émulateur comme sur un téléphone branché en USB.

Le dossier `client/.idea/`, créé par `flutter create`, ne sert que si l’on ouvre `client/` seul.

### 13.3 PhpStorm : ouvrir `server/`

PhpStorm est conseillé mais pas obligatoire : il est payant, et les vérifications du serveur passent par `make`, sans éditeur. Il s’installe depuis [jetbrains.com/phpstorm](https://www.jetbrains.com/phpstorm/download/), ou avec JetBrains Toolbox.

**File > Open**, puis le dossier `server/` du dépôt. PhpStorm y écrit sa configuration dans `server/.idea/`.

Les outils PHP tournent dans les conteneurs : pour vérifier le serveur, passez par `make server-check` et `make server-fix`, depuis la racine du dépôt.
