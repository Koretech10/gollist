<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

class Version20261223113819 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Impose qu’un article soit rangé dans une catégorie de sa propre liste : clé (category_id, shopping_list_id) de item vers category.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql(<<<'SQL'
            CREATE UNIQUE INDEX UNIQ_64C19C1BF39675023245BF9 ON category (id, shopping_list_id)
            SQL);
        $this->addSql(<<<'SQL'
            ALTER TABLE item
                ADD CONSTRAINT FK_ITEM_CATEGORY_SHOPPING_LIST FOREIGN KEY (category_id, shopping_list_id)
                REFERENCES category (id, shopping_list_id)
            SQL);
        $this->addSql(<<<'SQL'
            CREATE INDEX IDX_1F1B251E12469DE223245BF9 ON item (category_id, shopping_list_id)
            SQL);
    }

    public function down(Schema $schema): void
    {
        // La clé dépend de l’index unique qu’elle référence : elle part avant lui.
        $this->addSql(<<<'SQL'
            ALTER TABLE item DROP CONSTRAINT FK_ITEM_CATEGORY_SHOPPING_LIST
            SQL);
        $this->addSql(<<<'SQL'
            DROP INDEX IDX_1F1B251E12469DE223245BF9
            SQL);
        $this->addSql(<<<'SQL'
            DROP INDEX UNIQ_64C19C1BF39675023245BF9
            SQL);
    }
}
