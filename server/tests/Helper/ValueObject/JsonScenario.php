<?php

declare(strict_types=1);

namespace App\Tests\Helper\ValueObject;

/**
 * Objet JSON d’un scénario partagé (shared/scenarios/), lu avec des types
 * vérifiés. Il garde sa position dans le fichier (fichier, puis clés et
 * numéros d’éléments), que citent ses erreurs et les messages des tests.
 */
readonly class JsonScenario
{
    /**
     * @param array<string, mixed> $properties
     */
    private function __construct(
        private array $properties,
        private string $context,
    ) {
    }

    public static function fromFile(string $scenarioPath): self
    {
        $scenarioContent = \file_get_contents($scenarioPath);
        if (false === $scenarioContent) {
            throw new \RuntimeException(\sprintf('Scénario illisible : %s.', $scenarioPath));
        }

        return self::fromJson($scenarioContent, $scenarioPath);
    }

    /**
     * @param string $context fichier d’où vient le JSON, pour les messages
     *
     * @throws \JsonException            si le texte n’est pas du JSON
     * @throws \UnexpectedValueException si ce n’est pas un objet JSON
     */
    public static function fromJson(string $scenarioJson, string $context): self
    {
        // Objets décodés en \stdClass, et non en tableaux associatifs : sinon
        // {} et [] donnent tous deux [], et une liste vide passerait pour un
        // objet, ce que le lecteur Dart refuse.
        return self::fromDecodedValue(
            \json_decode($scenarioJson, associative: false, flags: \JSON_THROW_ON_ERROR),
            $context,
        );
    }

    /**
     * @param mixed $decodedValue valeur décodée par json_decode() sans
     *                            tableaux associatifs : un objet JSON est
     *                            un \stdClass, une liste JSON un tableau
     *
     * @throws \UnexpectedValueException si la valeur n’est pas un objet JSON
     */
    public static function fromDecodedValue(mixed $decodedValue, string $context): self
    {
        if (!$decodedValue instanceof \stdClass) {
            throw new \UnexpectedValueException(\sprintf('%s : objet JSON attendu.', $context));
        }

        $properties = [];
        foreach (\get_object_vars($decodedValue) as $key => $propertyValue) {
            $properties[(string) $key] = $propertyValue;
        }

        return new self($properties, $context);
    }

    /**
     * Fichier et position de cet objet, pour les messages d’erreur.
     */
    public function getContext(): string
    {
        return $this->context;
    }

    public function has(string $key): bool
    {
        return \array_key_exists($key, $this->properties);
    }

    public function getString(string $key): string
    {
        $propertyValue = $this->properties[$key] ?? null;
        if (!\is_string($propertyValue)) {
            throw new \UnexpectedValueException(\sprintf('%s : chaîne attendue pour « %s ».', $this->context, $key));
        }

        return $propertyValue;
    }

    /**
     * La clé doit être présente ; sa valeur peut être null.
     */
    public function getNullableString(string $key): ?string
    {
        if (!$this->has($key)) {
            throw new \UnexpectedValueException(\sprintf('%s : clé « %s » manquante.', $this->context, $key));
        }
        if (null === $this->properties[$key]) {
            return null;
        }

        return $this->getString($key);
    }

    public function getInt(string $key): int
    {
        $propertyValue = $this->properties[$key] ?? null;
        if (!\is_int($propertyValue)) {
            throw new \UnexpectedValueException(\sprintf('%s : entier attendu pour « %s ».', $this->context, $key));
        }

        return $propertyValue;
    }

    /**
     * Une valeur JSON simple : texte, booléen, nombre ou null, comme la
     * valeur d’un champ dans une opération. La clé doit être présente.
     */
    public function getNullableScalar(string $key): string|int|float|bool|null
    {
        if (!$this->has($key)) {
            throw new \UnexpectedValueException(\sprintf('%s : clé « %s » manquante.', $this->context, $key));
        }
        $propertyValue = $this->properties[$key];
        if (null !== $propertyValue && !\is_scalar($propertyValue)) {
            throw new \UnexpectedValueException(\sprintf('%s : texte, booléen, nombre ou null attendu pour « %s ».', $this->context, $key));
        }

        return $propertyValue;
    }

    /**
     * Un objet JSON, ou null. La clé doit être présente.
     */
    public function getNullableObject(string $key): ?self
    {
        if (!$this->has($key)) {
            throw new \UnexpectedValueException(\sprintf('%s : clé « %s » manquante.', $this->context, $key));
        }
        if (null === $this->properties[$key]) {
            return null;
        }

        return self::fromDecodedValue($this->properties[$key], \sprintf('%s, %s', $this->context, $key));
    }

    /**
     * Un objet JSON dont chaque valeur est simple (texte, booléen, nombre ou
     * null), par exemple les champs d’une entité créée, rangés par nom.
     *
     * @return array<string, string|int|float|bool|null>
     */
    public function getNullableScalarsByName(string $key): array
    {
        $decodedScalars = self::fromDecodedValue($this->properties[$key] ?? null, \sprintf('%s, %s', $this->context, $key));
        $scalarsByName = [];
        foreach (\array_keys($decodedScalars->properties) as $name) {
            $scalarsByName[$name] = $decodedScalars->getNullableScalar($name);
        }

        return $scalarsByName;
    }

    /**
     * Un objet JSON dont chaque valeur est un objet, par exemple les
     * appareils d’un scénario, rangés par nom.
     *
     * @return array<string, self>
     */
    public function getObjectsByName(string $key): array
    {
        $objectsByName = [];
        $decodedObjects = self::fromDecodedValue($this->properties[$key] ?? null, \sprintf('%s, %s', $this->context, $key));
        foreach ($decodedObjects->properties as $name => $decodedObject) {
            $objectsByName[$name] = self::fromDecodedValue($decodedObject, \sprintf('%s, %s.%s', $this->context, $key, $name));
        }

        return $objectsByName;
    }

    /**
     * Une liste JSON d’objets, par exemple les étapes d’un scénario.
     *
     * @return list<self>
     */
    public function getObjectList(string $key): array
    {
        $decodedList = $this->properties[$key] ?? null;
        if (!\is_array($decodedList) || !\array_is_list($decodedList)) {
            throw new \UnexpectedValueException(\sprintf('%s : liste JSON attendue pour « %s ».', $this->context, $key));
        }

        $objects = [];
        foreach ($decodedList as $index => $decodedObject) {
            $objects[] = self::fromDecodedValue($decodedObject, \sprintf('%s, %s n°%d', $this->context, $key, $index + 1));
        }

        return $objects;
    }
}
