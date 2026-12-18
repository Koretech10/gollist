# Commandes de développement de Gollist. `make help` les liste.

.DEFAULT_GOAL := help

.PHONY: help doctor up down

help: ## Liste les commandes disponibles
	@awk 'BEGIN { FS = ":.*## " } /^[a-z-]+:.*## / { printf "  %-12s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

doctor: ## Vérifie le poste de développement (outils, versions, réglages)
	@bash scripts/doctor.sh

# Les fichiers d’exploitation sont dans ops/ : la surcharge de développement
# s’ajoute explicitement au fichier principal.
DOCKER_COMPOSE = docker compose --file ops/compose.yaml --file ops/compose.override.yaml

# Composer tourne dans un conteneur jetable, avec l’utilisateur du poste :
# les fichiers créés dans server/ lui appartiennent.
COMPOSER = $(DOCKER_COMPOSE) run --rm --no-deps --user "$$(id -u):$$(id -g)" --env HOME=/tmp php composer

up: server/vendor/autoload.php ## Installe les dépendances PHP, construit et démarre les conteneurs
	@$(DOCKER_COMPOSE) up --build --wait

# Réinstalle les dépendances quand composer.json ou composer.lock change.
server/vendor/autoload.php: server/composer.json server/composer.lock
	@$(DOCKER_COMPOSE) build php
	@$(COMPOSER) install --no-interaction --no-progress
	@touch $@

down: ## Arrête les conteneurs (les données de la base sont conservées)
	@$(DOCKER_COMPOSE) down
