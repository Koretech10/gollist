<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261221212836 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Crée la table des listes de courses, shopping_list, avec le HLC de chaque champ et les positions triées dans l’ordre binaire.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE TABLE shopping_list (
                id VARCHAR(26) NOT NULL,
                name VARCHAR(255) NOT NULL,
                name_hlc VARCHAR(45) NOT NULL,
                is_archived BOOLEAN NOT NULL,
                is_archived_hlc VARCHAR(45) NOT NULL,
                position VARCHAR(255) NOT NULL COLLATE "C",
                position_hlc VARCHAR(45) NOT NULL,
                deleted_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL,
                deleted_hlc VARCHAR(45) DEFAULT NULL,
                PRIMARY KEY (id)
            )
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            DROP TABLE shopping_list
            SQL);
    }
}
