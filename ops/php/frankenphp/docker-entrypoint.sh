#!/bin/sh
set -e

if [ "$1" = 'frankenphp' ] || [ "$1" = 'php' ] || [ "$1" = 'bin/console' ]; then
    # Le conteneur n’installe rien : les dépendances sont installées en amont
    # (make up), dans un conteneur jetable lancé avec l’utilisateur du poste.
    if [ ! -f vendor/autoload_runtime.php ]; then
        echo 'Dépendances PHP absentes (server/vendor/) : lancez « make up ».' >&2
        exit 1
    fi

    # Affiche la version de Symfony, ou l’erreur d’initialisation du projet.
    php bin/console -V

    echo 'PHP app ready!'
fi

exec docker-php-entrypoint "$@"
