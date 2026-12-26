<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261223120829 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Crée le journal des opérations de synchronisation, operation.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE TABLE operation (
                id VARCHAR(26) NOT NULL,
                action_id VARCHAR(26) NOT NULL,
                device_id VARCHAR(26) NOT NULL,
                kind VARCHAR(10) NOT NULL,
                entity_type VARCHAR(20) NOT NULL,
                entity_id VARCHAR(26) NOT NULL,
                field VARCHAR(50) DEFAULT NULL,
                value JSON DEFAULT NULL,
                hlc VARCHAR(45) NOT NULL,
                previous_hlc VARCHAR(45) DEFAULT NULL,
                server_sequence BIGINT NOT NULL,
                author_id VARCHAR(26) NOT NULL,
                PRIMARY KEY (id)
            )
            SQL);
        $this->addSql(<<<'SQL'
            CREATE UNIQUE INDEX UNIQ_1981A66DA47657C3 ON operation (hlc)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE UNIQUE INDEX UNIQ_1981A66D90235697 ON operation (server_sequence)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_1981A66DF675F31B ON operation (author_id)
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE operation
                ADD CONSTRAINT FK_1981A66DF675F31B FOREIGN KEY (author_id) REFERENCES app_user (id) NOT DEFERRABLE
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            DROP TABLE operation
            SQL);
    }
}
