<?php

declare(strict_types=1);

namespace App\Doctrine\EventListener;

use Doctrine\Bundle\DoctrineBundle\Attribute\AsDoctrineListener;
use Doctrine\DBAL\Schema\ForeignKeyConstraint;
use Doctrine\DBAL\Schema\TableEditor;
use Doctrine\ORM\Tools\Event\GenerateSchemaEventArgs;
use Doctrine\ORM\Tools\ToolEvents;

/**
 * Impose en base qu’un article soit rangé dans une catégorie de sa propre
 * liste : la clé (category_id, shopping_list_id) de item référence
 * (id, shopping_list_id) de category. Le mapping de Doctrine ne sait
 * joindre que la clé primaire : la contrainte est ajoutée au schéma qu’il
 * génère, pour que doctrine:migrations:diff et la validation du schéma la
 * connaissent.
 */
#[AsDoctrineListener(event: ToolEvents::postGenerateSchema)]
class ItemCategoryForeignKeyListener
{
    public const string CONSTRAINT_NAME = 'FK_ITEM_CATEGORY_SHOPPING_LIST';

    public function postGenerateSchema(GenerateSchemaEventArgs $generateSchemaEventArgs): void
    {
        $categoryOfTheSameShoppingList = ForeignKeyConstraint::editor()
            ->setUnquotedName(self::CONSTRAINT_NAME)
            ->setUnquotedReferencingColumnNames('category_id', 'shopping_list_id')
            ->setUnquotedReferencedTableName('category')
            ->setUnquotedReferencedColumnNames('id', 'shopping_list_id')
            ->create()
        ;

        $generateSchemaEventArgs->setSchema(
            $generateSchemaEventArgs->getSchema()
                ->edit()
                ->modifyTableByUnquotedName(
                    'item',
                    static function (TableEditor $itemTableEditor) use ($categoryOfTheSameShoppingList): void {
                        $itemTableEditor->addForeignKeyConstraint($categoryOfTheSameShoppingList);
                    },
                )
                ->create(),
        );
    }
}
