# Commandes de développement de Gollist. `make help` les liste.

.DEFAULT_GOAL := help

.PHONY: help doctor hooks editorconfig-check check up down server-lint server-check server-fix client-lint client-check client-fix client-gen client-run

help: ## Liste les commandes disponibles
	@awk 'BEGIN { FS = ":.*## " } /^[a-z-]+:.*## / { printf "  %-18s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

doctor: ## Vérifie le poste de développement (outils, versions, réglages)
	@bash scripts/doctor.sh

hooks: ## Active les hooks pre-commit et pre-push du dépôt (.githooks/)
	@git config core.hooksPath .githooks
	@echo 'Hooks pre-commit et pre-push activés.'

# Format de tous les fichiers du dépôt (.editorconfig), vérifié dans un
# conteneur jetable. Exclusions : .editorconfig-checker.json.
#
# L’outil passe par Git pour écarter les fichiers ignorés (build/,
# .dart_tool/…). Dans un worktree, le dossier .git du dépôt est ailleurs :
# il est monté aussi, au même chemin, sans quoi l’outil analyserait tout.
EDITORCONFIG_CHECKER = mstruebing/editorconfig-checker:4.1.0
GIT_COMMON_DIR = $(shell git rev-parse --path-format=absolute --git-common-dir)

editorconfig-check: ## Vérifie le format de tous les fichiers (.editorconfig)
	@docker run --rm --user "$$(id -u):$$(id -g)" --volume "$$(pwd):/check:ro" \
		--volume "$(GIT_COMMON_DIR):$(GIT_COMMON_DIR):ro" --workdir /check \
		$(EDITORCONFIG_CHECKER) editorconfig-checker -config .editorconfig-checker.json

# Tout le dépôt : format des fichiers, serveur, puis client. Les scénarios
# partagés (shared/scenarios/) sont joués des deux côtés.
check: editorconfig-check server-check client-check ## Vérifie tout le dépôt : format, serveur, client

# Les fichiers d’exploitation sont dans ops/ : la surcharge de développement
# s’ajoute explicitement au fichier principal.
DOCKER_COMPOSE = docker compose --file ops/compose.yaml --file ops/compose.override.yaml

# Les outils PHP tournent dans un conteneur jetable, avec l’utilisateur du
# poste : les fichiers créés ou modifiés dans server/ lui appartiennent.
PHP_RUN = $(DOCKER_COMPOSE) run --rm --user "$$(id -u):$$(id -g)" --env HOME=/tmp
COMPOSER = $(PHP_RUN) --no-deps php composer

# Style, puis analyse statique (sur le conteneur de dev compilé).
SERVER_LINTERS = vendor/bin/php-cs-fixer check --config=config/checkers/php-cs-fixer.php --diff \
	&& bin/console cache:warmup --quiet \
	&& vendor/bin/phpstan analyse --configuration=config/checkers/phpstan.neon --no-progress --memory-limit=512M

# Les linters, puis les tests sur la base de test, créée et migrée au besoin.
SERVER_CHECKS = $(SERVER_LINTERS) \
	&& bin/console doctrine:database:create --env=test --if-not-exists --quiet \
	&& bin/console doctrine:migrations:migrate --env=test --no-interaction --allow-no-migration --quiet \
	&& vendor/bin/phpunit --configuration=config/checkers/phpunit.xml

up: server/vendor/autoload.php ## Installe les dépendances PHP, démarre les conteneurs, migre la base
	@$(DOCKER_COMPOSE) up --build --wait
	@$(DOCKER_COMPOSE) exec php bin/console doctrine:migrations:migrate --no-interaction --allow-no-migration

# Réinstalle les dépendances quand composer.json ou composer.lock change.
server/vendor/autoload.php: server/composer.json server/composer.lock
	@$(DOCKER_COMPOSE) build php
	@$(COMPOSER) install --no-interaction --no-progress
	@touch $@

down: ## Arrête les conteneurs (les données de la base sont conservées)
	@$(DOCKER_COMPOSE) down

# Sans la base : les linters n’en ont pas besoin.
server-lint: server/vendor/autoload.php ## Vérifie le style et l’analyse statique du serveur, sans les tests
	@$(PHP_RUN) --no-deps php sh -c '$(SERVER_LINTERS)'

server-check: server/vendor/autoload.php ## Vérifie le serveur : style, PHPStan, tests
	@$(PHP_RUN) php sh -c '$(SERVER_CHECKS)'

server-fix: server/vendor/autoload.php ## Corrige le style du serveur (PHP-CS-Fixer)
	@$(PHP_RUN) --no-deps php vendor/bin/php-cs-fixer fix --config=config/checkers/php-cs-fixer.php

# Flutter tourne sur le poste (voir docs/installation-poste-dev.md).
# Format, puis analyse statique sans aucune information tolérée.
client-lint: ## Vérifie le format et l’analyse statique du client, sans les tests
	@cd client && dart format --output=none --set-exit-if-changed . \
		&& flutter analyze --fatal-infos

client-check: client-lint ## Vérifie le client : format, analyse statique, tests
	@cd client && flutter test

client-fix: ## Corrige le format du client (dart format)
	@cd client && dart format .

# Code drift (*.g.dart), puis schéma de chaque version de la base locale
# (drift_schemas/) et outils des tests de migration (test/database/).
# drift_dev refuse un schéma modifié sans nouvelle schemaVersion.
client-gen: ## Génère le code drift et les schémas de la base locale
	@cd client && dart run build_runner build \
		&& dart run drift_dev make-migrations \
		&& dart run drift_dev schema generate drift_schemas/gollist_database/ test/database/gollist_database/generated/

# Réglages de compilation du client de développement : l’autorité de
# certification locale de Caddy, en base64 (son certificat public seulement).
CLIENT_DEBUG_DEFINES = client/build/debug_defines.json

# « adb reverse » fait répondre https://localhost sur l’appareil comme sur le
# poste : le certificat de Caddy ne vaut que pour ce nom, pas pour 10.0.2.2.
client-run: ## Lance le client en debug sur l’appareil Android branché ou émulé
	@mkdir -p $(dir $(CLIENT_DEBUG_DEFINES))
	@authority=$$($(DOCKER_COMPOSE) exec -T php base64 -w 0 /data/caddy/pki/authorities/local/root.crt) \
		&& printf '{"GOLLIST_DEBUG_AUTHORITY": "%s"}\n' "$$authority" > $(CLIENT_DEBUG_DEFINES)
	@adb reverse tcp:443 tcp:443
	@cd client && flutter run --dart-define-from-file=build/debug_defines.json
