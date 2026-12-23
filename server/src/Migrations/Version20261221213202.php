<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261221213202 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Crée la table des pierres tombales des entités supprimées sans être connues du serveur, orphan_tombstone.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE TABLE orphan_tombstone (
                entity_id VARCHAR(26) NOT NULL,
                entity_type VARCHAR(20) NOT NULL,
                deleted_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL,
                deleted_hlc VARCHAR(45) NOT NULL,
                PRIMARY KEY (entity_id)
            )
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            DROP TABLE orphan_tombstone
            SQL);
    }
}
