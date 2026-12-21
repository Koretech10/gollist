<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261221130637 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Ajoute la date de dernier usage des jetons de session, initialisée à leur création.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            ALTER TABLE access_token ADD last_used_at TIMESTAMP(0) WITHOUT TIME ZONE
            SQL);
        $this->addSql(<<<'SQL'
            UPDATE access_token SET last_used_at = created_at
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE access_token ALTER last_used_at SET NOT NULL
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            ALTER TABLE access_token DROP last_used_at
            SQL);
    }
}
