<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261221213054 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Crée la table des articles, item, supprimés avec leur liste à la purge.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE TABLE item (
                id VARCHAR(26) NOT NULL,
                category_hlc VARCHAR(45) NOT NULL,
                label VARCHAR(255) NOT NULL,
                label_hlc VARCHAR(45) NOT NULL,
                is_checked BOOLEAN NOT NULL,
                is_checked_hlc VARCHAR(45) NOT NULL,
                checked_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL,
                position VARCHAR(255) NOT NULL COLLATE "C",
                position_hlc VARCHAR(45) NOT NULL,
                deleted_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL,
                deleted_hlc VARCHAR(45) DEFAULT NULL,
                shopping_list_id VARCHAR(26) NOT NULL,
                category_id VARCHAR(26) NOT NULL,
                checked_by_id VARCHAR(26) DEFAULT NULL,
                updated_by_id VARCHAR(26) NOT NULL,
                PRIMARY KEY (id)
            )
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_1F1B251E23245BF9 ON item (shopping_list_id)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_1F1B251E12469DE2 ON item (category_id)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_1F1B251E2199DB86 ON item (checked_by_id)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_1F1B251E896DBBDE ON item (updated_by_id)
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE item
                ADD CONSTRAINT FK_1F1B251E23245BF9 FOREIGN KEY (shopping_list_id)
                REFERENCES shopping_list (id) ON DELETE CASCADE NOT DEFERRABLE
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE item
                ADD CONSTRAINT FK_1F1B251E12469DE2 FOREIGN KEY (category_id)
                REFERENCES category (id) NOT DEFERRABLE
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE item
                ADD CONSTRAINT FK_1F1B251E2199DB86 FOREIGN KEY (checked_by_id)
                REFERENCES app_user (id)
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE item
                ADD CONSTRAINT FK_1F1B251E896DBBDE FOREIGN KEY (updated_by_id)
                REFERENCES app_user (id) NOT DEFERRABLE
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            DROP TABLE item
            SQL);
    }
}
