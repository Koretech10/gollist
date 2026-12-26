<?php

declare(strict_types=1);

namespace App\Validator\ShoppingList;

use Symfony\Component\Validator\Constraint;

/**
 * Un article n’est rangé que dans une catégorie de sa liste, à sa création
 * comme à son déplacement (F06). Se pose sur la classe qui porte un lot
 * d’opérations.
 */
#[\Attribute(\Attribute::TARGET_CLASS)]
class ItemCategoryInSameList extends Constraint
{
    public string $message = 'La catégorie « {{ category }} » n’appartient pas à la liste de l’article « {{ item }} ».';

    public function getTargets(): string
    {
        return self::CLASS_CONSTRAINT;
    }
}
