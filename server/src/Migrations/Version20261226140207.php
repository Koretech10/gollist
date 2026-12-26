<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261226140207 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Crée les notifications d’écrasement, notification.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE TABLE notification (
                id VARCHAR(26) NOT NULL,
                is_read BOOLEAN NOT NULL,
                recipient_id VARCHAR(26) NOT NULL,
                overwritten_operation_id VARCHAR(26) NOT NULL,
                winning_operation_id VARCHAR(26) NOT NULL,
                PRIMARY KEY (id)
            )
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_BF5476CAE92F8F78 ON notification (recipient_id)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_BF5476CAB0BBB55E ON notification (overwritten_operation_id)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_BF5476CAEB5FFE08 ON notification (winning_operation_id)
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE notification
                ADD CONSTRAINT FK_BF5476CAE92F8F78 FOREIGN KEY (recipient_id) REFERENCES app_user (id) NOT DEFERRABLE
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE notification
                ADD CONSTRAINT FK_BF5476CAB0BBB55E FOREIGN KEY (overwritten_operation_id) REFERENCES operation (id) NOT DEFERRABLE
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE notification
                ADD CONSTRAINT FK_BF5476CAEB5FFE08 FOREIGN KEY (winning_operation_id) REFERENCES operation (id) NOT DEFERRABLE
            SQL);
    }

    public function down(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            DROP TABLE notification
            SQL);
    }
}
