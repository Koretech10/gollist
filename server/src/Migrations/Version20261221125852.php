<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261221125852 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Crée la table des jetons de session, access_token, supprimés avec leur compte.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE TABLE access_token (
                id VARCHAR(26) NOT NULL,
                token_hash VARCHAR(64) NOT NULL,
                created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL,
                user_id VARCHAR(26) NOT NULL,
                PRIMARY KEY (id)
            )
            SQL);
        $this->addSql(<<<'SQL'
            CREATE UNIQUE INDEX UNIQ_B6A2DD68B3BC57DA ON access_token (token_hash)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_B6A2DD68A76ED395 ON access_token (user_id)
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE access_token
                ADD CONSTRAINT FK_B6A2DD68A76ED395 FOREIGN KEY (user_id)
                REFERENCES app_user (id) ON DELETE CASCADE NOT DEFERRABLE
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            DROP TABLE access_token
            SQL);
    }
}
