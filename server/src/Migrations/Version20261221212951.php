<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261221212951 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Crée la table des catégories, category, supprimées avec leur liste à la purge.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE TABLE category (
                id VARCHAR(26) NOT NULL,
                name VARCHAR(255) NOT NULL,
                name_hlc VARCHAR(45) NOT NULL,
                position VARCHAR(255) NOT NULL COLLATE "C",
                position_hlc VARCHAR(45) NOT NULL,
                is_default BOOLEAN NOT NULL,
                deleted_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL,
                deleted_hlc VARCHAR(45) DEFAULT NULL,
                shopping_list_id VARCHAR(26) NOT NULL,
                PRIMARY KEY (id)
            )
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_64C19C123245BF9 ON category (shopping_list_id)
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE category
                ADD CONSTRAINT FK_64C19C123245BF9 FOREIGN KEY (shopping_list_id)
                REFERENCES shopping_list (id) ON DELETE CASCADE NOT DEFERRABLE
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            DROP TABLE category
            SQL);
    }
}
