<?php

declare(strict_types=1);

namespace App\Domain\ShoppingList\Exception;

class CategoryOfAnotherShoppingListException extends \Exception
{
    public static function forItemAndCategory(string $itemId, string $categoryId): self
    {
        return new self(\sprintf('L’article « %s » ne peut pas être rangé dans la catégorie « %s », qui appartient à une autre liste.', $itemId, $categoryId));
    }
}
