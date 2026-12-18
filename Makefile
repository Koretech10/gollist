# Commandes de développement de Gollist. `make help` les liste.

.DEFAULT_GOAL := help

.PHONY: help doctor

help: ## Liste les commandes disponibles
	@awk 'BEGIN { FS = ":.*## " } /^[a-z-]+:.*## / { printf "  %-12s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

doctor: ## Vérifie le poste de développement (outils, versions, réglages)
	@bash scripts/doctor.sh
