# Commandes de développement courantes. `make help` liste les cibles.
# Les commandes serveur tournent dans le conteneur `php` de compose.yaml,
# dont le répertoire de travail est le projet Symfony (server/).

COMPOSE := docker compose
PHP     := $(COMPOSE) exec -T php
CLIENT  := cd client &&

.DEFAULT_GOAL := help
.PHONY: help hooks up down check server-check server-fix client-gen client-check client-fix client-coverage

help: ## Liste les cibles
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "} {printf "  %-16s %s\n", $$1, $$2}'

hooks: ## Active le hook pre-commit du dépôt
	git config core.hooksPath .githooks

up: ## Démarre les conteneurs
	$(COMPOSE) up -d

down: ## Arrête les conteneurs
	$(COMPOSE) down

check: server-check client-check ## Toutes les vérifications

server-check: ## Style, analyse statique et tests du serveur
	$(PHP) vendor/bin/php-cs-fixer fix --dry-run --diff
	$(PHP) vendor/bin/phpstan analyse
	$(PHP) bin/phpunit

server-fix: ## Corrige le style PHP
	$(PHP) vendor/bin/php-cs-fixer fix

client-gen: ## Régénère les fichiers drift
	$(CLIENT) dart run build_runner build --delete-conflicting-outputs

client-check: ## Format, analyse statique et tests du client
	$(CLIENT) dart format --output=none --set-exit-if-changed .
	$(CLIENT) flutter analyze --fatal-infos
	$(CLIENT) flutter test

client-fix: ## Formate le code Dart
	$(CLIENT) dart format .

client-coverage: ## Tests du client avec couverture des branches
	$(CLIENT) flutter test --coverage --branch-coverage
