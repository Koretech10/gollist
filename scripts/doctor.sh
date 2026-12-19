#!/usr/bin/env bash
# Diagnostic du poste de développement : vérifie chaque outil décrit dans
# docs/installation-poste-dev.md et indique comment installer ce qui manque.
#
# N'installe rien et n'utilise jamais sudo : les commandes affichées sont à
# lancer par le développeur. Se lance sans make (bash scripts/doctor.sh),
# puisque make peut lui-même manquer.
#
# Code de sortie : 0 si tous les outils indispensables sont prêts, 1 sinon.
# Les éléments facultatifs (émulateur, téléphone en USB) ne changent pas le
# code de sortie : un seul des deux suffit pour lancer l'application.

set -u

readonly INSTALLATION_GUIDE='docs/installation-poste-dev.md'
readonly COMPOSE_MINIMUM_VERSION='2.24'
# La version minimale de Flutter est celle qu'exige le client.
readonly CLIENT_PUBSPEC="$(dirname "${BASH_SOURCE[0]}")/../client/pubspec.yaml"

missing_required_count=0
missing_optional_count=0

if [ -t 1 ]; then
    readonly COLOR_GREEN=$'\e[32m'
    readonly COLOR_RED=$'\e[31m'
    readonly COLOR_BOLD=$'\e[1m'
    readonly COLOR_RESET=$'\e[0m'
else
    readonly COLOR_GREEN=''
    readonly COLOR_RED=''
    readonly COLOR_BOLD=''
    readonly COLOR_RESET=''
fi

# Les commandes d'installation affichées ne valent que pour Debian, Ubuntu et
# leurs dérivés ; ailleurs, on renvoie à la documentation officielle.
is_debian_like=false
if [ -r /etc/os-release ]; then
    os_identifiers="$(. /etc/os-release && echo "${ID:-} ${ID_LIKE:-}")"
    case " $os_identifiers " in
        *' debian '* | *' ubuntu '*) is_debian_like=true ;;
    esac
fi

print_title() {
    printf '\n%s%s%s\n' "$COLOR_BOLD" "$1" "$COLOR_RESET"
}

report_ok() {
    local check_label="$1"
    local check_detail="$2"
    printf '  %s✓%s %s : %s\n' "$COLOR_GREEN" "$COLOR_RESET" "$check_label" "$check_detail"
}

# Arguments : required|optional, libellé, problème constaté, section du guide,
# commandes Debian/Ubuntu (une par ligne, vide si aucune), documentation officielle.
report_missing() {
    local requirement_level="$1"
    local check_label="$2"
    local problem_description="$3"
    local guide_section="$4"
    local debian_commands="$5"
    local official_documentation_url="$6"

    if [ "$requirement_level" = 'required' ]; then
        missing_required_count=$((missing_required_count + 1))
        printf '  %s✗%s %s : %s\n' "$COLOR_RED" "$COLOR_RESET" "$check_label" "$problem_description"
    else
        missing_optional_count=$((missing_optional_count + 1))
        printf '  %s✗%s %s (facultatif) : %s\n' "$COLOR_RED" "$COLOR_RESET" "$check_label" "$problem_description"
    fi

    if [ "$is_debian_like" = true ]; then
        if [ -n "$debian_commands" ]; then
            printf '      À lancer :\n'
            printf '%s\n' "$debian_commands" | sed 's/^/        /'
        fi
        printf '      Voir : %s, section %s\n' "$INSTALLATION_GUIDE" "$guide_section"
    else
        printf '      Voir : %s\n' "$official_documentation_url"
    fi
}

# Vrai si la version $1 est supérieure ou égale à la version $2.
version_is_at_least() {
    local actual_version="$1"
    local minimum_version="$2"
    local lowest_version
    lowest_version="$(printf '%s\n%s\n' "$minimum_version" "$actual_version" | sort -V | head -n 1)"
    [ "$lowest_version" = "$minimum_version" ]
}

# Groupe déclaré pour le compte dans /etc/group.
user_is_in_group() {
    id -nG "$(id -un)" | tr ' ' '\n' | grep -qx "$1"
}

# Groupe vu par la session courante : un ajout récent n'y apparaît qu'après
# un redémarrage (une déconnexion ne suffit pas toujours sous GNOME).
session_has_group() {
    id -nG | tr ' ' '\n' | grep -qx "$1"
}

# Explique comment obtenir un groupe manquant, selon qu'il est déjà déclaré
# ou non.
report_missing_group() {
    local requirement_level="$1"
    local check_label="$2"
    local group_name="$3"
    local guide_section="$4"
    local official_documentation_url="$5"

    if user_is_in_group "$group_name"; then
        report_missing "$requirement_level" "$check_label" \
            "votre compte est dans le groupe $group_name, mais cette session ne le voit pas encore : redémarrez le poste" \
            "$guide_section" '' "$official_documentation_url"
    else
        report_missing "$requirement_level" "$check_label" \
            "votre compte n'est pas dans le groupe $group_name ; redémarrez le poste après l'avoir ajouté" \
            "$guide_section" "sudo usermod -aG $group_name \$USER" "$official_documentation_url"
    fi
}

check_base_tool() {
    local command_name="$1"
    local package_name="$2"
    if command -v "$command_name" >/dev/null 2>&1; then
        report_ok "$command_name" "$(command -v "$command_name")"
    else
        report_missing required "$command_name" 'absent' '1' \
            "sudo apt install $package_name" \
            "installez le paquet $package_name avec le gestionnaire de paquets de votre distribution"
    fi
}

check_base_tools() {
    print_title 'Outils de base'
    check_base_tool make make
    check_base_tool curl curl
    check_base_tool unzip unzip
    check_base_tool xz xz-utils
    check_base_tool zip zip
    check_glu_library
}

# libglu1-mesa est une bibliothèque, sans commande : on cherche son fichier,
# aux emplacements des distributions courantes.
check_glu_library() {
    local glu_library_path
    for glu_library_path in /usr/lib/*/libGLU.so.1 /usr/lib64/libGLU.so.1 /usr/lib/libGLU.so.1; do
        if [ -e "$glu_library_path" ]; then
            report_ok 'libglu1-mesa' "$glu_library_path"
            return
        fi
    done
    report_missing required 'libglu1-mesa' 'bibliothèque libGLU.so.1 absente' '1' \
        'sudo apt install libglu1-mesa' \
        'installez la bibliothèque GLU de Mesa avec le gestionnaire de paquets de votre distribution'
}

check_docker() {
    local docker_documentation_url='https://docs.docker.com/engine/install/'
    print_title 'Docker'

    if ! command -v docker >/dev/null 2>&1; then
        report_missing required 'Docker Engine' 'absent' '2' '' "$docker_documentation_url"
        return
    fi
    report_ok 'Docker Engine' "$(docker --version)"

    local compose_version
    compose_version="$(docker compose version --short 2>/dev/null)"
    compose_version="${compose_version#v}"
    if [ -z "$compose_version" ]; then
        report_missing required 'Docker Compose' 'plugin absent' '2.3' \
            'sudo apt install docker-compose-plugin' "$docker_documentation_url"
    elif ! version_is_at_least "$compose_version" "$COMPOSE_MINIMUM_VERSION"; then
        report_missing required 'Docker Compose' \
            "version $compose_version, il faut $COMPOSE_MINIMUM_VERSION ou plus" '2.3' \
            $'sudo apt update\nsudo apt install --only-upgrade docker-compose-plugin' \
            "$docker_documentation_url"
    else
        report_ok 'Docker Compose' "version $compose_version"
    fi

    local docker_info_error
    if docker_info_error="$(docker info 2>&1 >/dev/null)"; then
        report_ok 'Docker sans sudo' 'le démon répond'
    elif [[ "$docker_info_error" == *'permission denied'* ]]; then
        report_missing_group required 'Docker sans sudo' docker '2.4' \
            'https://docs.docker.com/engine/install/linux-postinstall/'
    else
        report_missing required 'Docker sans sudo' 'le démon Docker ne répond pas' '2.3' \
            'sudo systemctl start docker' "$docker_documentation_url"
    fi
}

check_android_studio() {
    print_title 'Android Studio et SDK Android'

    local studio_launcher
    local studio_launcher_path=''
    for studio_launcher in \
        "$HOME/android-studio/bin/studio" \
        "$HOME/android-studio/bin/studio.sh" \
        /opt/android-studio/bin/studio.sh \
        /usr/local/android-studio/bin/studio.sh \
        /snap/bin/android-studio; do
        if [ -x "$studio_launcher" ]; then
            studio_launcher_path="$studio_launcher"
            break
        fi
    done
    if [ -n "$studio_launcher_path" ]; then
        report_ok 'Android Studio' "$studio_launcher_path"
    else
        report_missing required 'Android Studio' 'introuvable' '3' '' \
            'https://developer.android.com/studio/install'
    fi
}

check_android_sdk() {
    local sdk_documentation_url='https://docs.flutter.dev/platform-integration/android/setup'

    if [ -z "${ANDROID_HOME:-}" ] || [ ! -d "$ANDROID_HOME" ]; then
        report_missing required 'ANDROID_HOME' 'variable absente ou dossier inexistant' '4.2' '' \
            'https://developer.android.com/tools/variables'
        return
    fi
    report_ok 'ANDROID_HOME' "$ANDROID_HOME"

    # Composants cochés dans le SDK Manager (section 4.1 du guide).
    local sdk_component_label
    local sdk_component_pattern
    while IFS='|' read -r sdk_component_label sdk_component_pattern; do
        if compgen -G "$ANDROID_HOME/$sdk_component_pattern" >/dev/null; then
            report_ok "$sdk_component_label" 'installé'
        else
            report_missing required "$sdk_component_label" 'absent du SDK' '4.1' '' "$sdk_documentation_url"
        fi
    done <<'EOF'
Platform-Tools|platform-tools/adb
Command-line Tools|cmdline-tools/latest/bin
Build-Tools|build-tools/*/aapt2
Plateforme Android|platforms/android-*
Emulator|emulator/emulator
EOF

    if [ -f "$ANDROID_HOME/licenses/android-sdk-license" ]; then
        report_ok 'Licences du SDK' 'acceptées'
    else
        report_missing required 'Licences du SDK' 'non acceptées' '5.3' \
            'flutter doctor --android-licenses' "$sdk_documentation_url"
    fi

    if command -v adb >/dev/null 2>&1; then
        report_ok 'adb dans le PATH' "$(command -v adb)"
    else
        report_missing required 'adb dans le PATH' 'absent' '4.2' '' \
            'https://developer.android.com/tools/variables'
    fi
}

check_flutter() {
    local flutter_documentation_url='https://docs.flutter.dev/install/manual'
    print_title 'Flutter'

    if ! command -v flutter >/dev/null 2>&1; then
        report_missing required 'Flutter' 'absent du PATH' '5' '' "$flutter_documentation_url"
        return
    fi

    local flutter_version_json
    local flutter_version
    local flutter_channel
    flutter_version_json="$(flutter --version --machine 2>/dev/null)"
    flutter_version="$(printf '%s' "$flutter_version_json" | sed -n 's/.*"frameworkVersion": *"\([^"]*\)".*/\1/p')"
    flutter_channel="$(printf '%s' "$flutter_version_json" | sed -n 's/.*"channel": *"\([^"]*\)".*/\1/p')"

    # Contrainte « flutter: ">=x.y.z" » de client/pubspec.yaml.
    local flutter_minimum_version
    flutter_minimum_version="$(sed -n 's/^ *flutter: *">=\([0-9.]*\)".*/\1/p' "$CLIENT_PUBSPEC" 2>/dev/null)"

    if [ "$flutter_channel" != 'stable' ]; then
        report_missing required 'Flutter' "canal « ${flutter_channel:-inconnu} », il faut le canal stable" '5' \
            'flutter channel stable' "$flutter_documentation_url"
    elif [ -n "$flutter_minimum_version" ] && ! version_is_at_least "$flutter_version" "$flutter_minimum_version"; then
        report_missing required 'Flutter' "version $flutter_version, il faut $flutter_minimum_version ou plus" '5' \
            'flutter upgrade' "$flutter_documentation_url"
    else
        report_ok 'Flutter' "version $flutter_version, canal stable"
    fi
}

check_chrome() {
    local web_documentation_url='https://docs.flutter.dev/platform-integration/web/setup'
    print_title 'Navigateur pour la PWA'

    if [ -n "${CHROME_EXECUTABLE:-}" ]; then
        if [ -x "$CHROME_EXECUTABLE" ]; then
            report_ok 'Chrome ou Chromium' "CHROME_EXECUTABLE=$CHROME_EXECUTABLE"
        else
            report_missing required 'Chrome ou Chromium' \
                "CHROME_EXECUTABLE désigne $CHROME_EXECUTABLE, qui n'est pas exécutable" '6' '' \
                "$web_documentation_url"
        fi
        return
    fi

    # Sans CHROME_EXECUTABLE, Flutter ne cherche que google-chrome.
    if command -v google-chrome >/dev/null 2>&1; then
        report_ok 'Chrome ou Chromium' "$(command -v google-chrome)"
        return
    fi

    local chromium_command
    local chromium_path=''
    for chromium_command in chromium chromium-browser; do
        if command -v "$chromium_command" >/dev/null 2>&1; then
            chromium_path="$(command -v "$chromium_command")"
            break
        fi
    done
    if [ -n "$chromium_path" ]; then
        report_missing required 'Chrome ou Chromium' \
            "Chromium est installé ($chromium_path), mais Flutter ne le trouve pas sans CHROME_EXECUTABLE" '6' \
            $'echo \'export CHROME_EXECUTABLE='"$chromium_path"$'\' >> ~/.profile\nsource ~/.profile' \
            "$web_documentation_url"
    else
        report_missing required 'Chrome ou Chromium' 'absent' '6' '' "$web_documentation_url"
    fi
}

check_kvm() {
    local kvm_documentation_url='https://developer.android.com/studio/run/emulator-acceleration#vm-linux'
    print_title 'Émulateur Android (KVM)'

    if [ ! -e /dev/kvm ]; then
        report_missing optional 'KVM' \
            "/dev/kvm absent : activez la virtualisation (VT-x ou AMD-V) dans le BIOS ou l'UEFI" '7.1' \
            $'sudo apt install cpu-checker\nkvm-ok' "$kvm_documentation_url"
    elif [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
        report_ok 'KVM' '/dev/kvm accessible'
    else
        report_missing_group optional 'KVM' kvm '7.2' "$kvm_documentation_url"
    fi
}

check_udev_rules() {
    local device_documentation_url='https://developer.android.com/studio/run/device#setting-up'
    print_title 'Téléphone en USB (règles udev)'

    local udev_rules_file
    local udev_rules_path=''
    for udev_rules_file in \
        /lib/udev/rules.d/51-android.rules \
        /usr/lib/udev/rules.d/51-android.rules \
        /etc/udev/rules.d/51-android.rules; do
        if [ -f "$udev_rules_file" ]; then
            udev_rules_path="$udev_rules_file"
            break
        fi
    done
    if [ -n "$udev_rules_path" ]; then
        report_ok 'Règles udev Android' "$udev_rules_path"
    else
        report_missing optional 'Règles udev Android' 'absentes' '8' \
            'sudo apt install android-sdk-platform-tools-common' "$device_documentation_url"
    fi

    # Les règles du paquet Debian donnent l'accès aux appareils au groupe plugdev.
    if [ "$is_debian_like" = true ]; then
        if session_has_group plugdev; then
            report_ok 'Groupe plugdev' 'actif'
        else
            report_missing_group optional 'Groupe plugdev' plugdev '8' "$device_documentation_url"
        fi
    fi
}

print_summary() {
    print_title 'Résultat'
    if [ "$missing_required_count" -eq 0 ]; then
        printf '  %s✓%s Tous les outils indispensables sont prêts.\n' "$COLOR_GREEN" "$COLOR_RESET"
    else
        printf '  %s✗%s %d élément(s) indispensable(s) à corriger.\n' "$COLOR_RED" "$COLOR_RESET" "$missing_required_count"
    fi
    if [ "$missing_optional_count" -gt 0 ]; then
        printf '  %d élément(s) facultatif(s) manquant(s) : il faut au moins l’émulateur ou un téléphone pour lancer l’application.\n' \
            "$missing_optional_count"
    fi
}

check_base_tools
check_docker
check_android_studio
check_android_sdk
check_flutter
check_chrome
check_kvm
check_udev_rules
print_summary

if command -v flutter >/dev/null 2>&1; then
    print_title 'flutter doctor'
    flutter doctor
fi

if [ "$missing_required_count" -gt 0 ]; then
    exit 1
fi
exit 0
