<?php

declare(strict_types=1);

namespace App\Doctrine\Type;

use App\Domain\Sync\Exception\InvalidHlcException;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\DBAL\Platforms\AbstractPlatform;
use Doctrine\DBAL\Types\Exception\InvalidType;
use Doctrine\DBAL\Types\Exception\ValueNotConvertible;
use Doctrine\DBAL\Types\Type;

/**
 * Colonne qui stocke un Hlc sous sa forme de 45 caractères : une entité
 * synchronisée manipule l’objet-valeur, jamais la chaîne, et une valeur
 * mal formée en base est signalée à la lecture.
 */
class HlcType extends Type
{
    public const string NAME = 'hlc';

    private const int FORMATTED_LENGTH = 45;

    public function getSQLDeclaration(array $column, AbstractPlatform $platform): string
    {
        return $platform->getStringTypeDeclarationSQL(['length' => self::FORMATTED_LENGTH]);
    }

    public function convertToDatabaseValue(mixed $value, AbstractPlatform $platform): ?string
    {
        if (null === $value) {
            return null;
        }
        if ($value instanceof Hlc) {
            return (string) $value;
        }

        throw InvalidType::new($value, self::NAME, ['null', Hlc::class]);
    }

    public function convertToPHPValue(mixed $value, AbstractPlatform $platform): ?Hlc
    {
        if (null === $value) {
            return null;
        }
        if (!\is_string($value)) {
            throw ValueNotConvertible::new($value, self::NAME);
        }

        try {
            return Hlc::fromString($value);
        } catch (InvalidHlcException $invalidHlcException) {
            throw ValueNotConvertible::new($value, self::NAME, $invalidHlcException->getMessage(), $invalidHlcException);
        }
    }
}
