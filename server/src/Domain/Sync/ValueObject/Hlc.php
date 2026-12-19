<?php

declare(strict_types=1);

namespace App\Domain\Sync\ValueObject;

use App\Domain\Sync\Exception\InvalidHlcException;

/**
 * Horodatage hybride d’une modification (HLC), au format du protocole :
 * `horodatage-compteur-appareil`, par exemple
 * `1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3`.
 *
 * La chaîne a toujours 45 caractères (CLAUDE.md §7) : l’ordre alphabétique
 * est donc l’ordre chronologique, et deux appareils ne produisent jamais le
 * même HLC.
 */
readonly class Hlc implements \Stringable
{
    public const int MAX_MILLISECONDS = 9999999999999;
    public const int MAX_COUNTER = 9999;

    // Un ULID commence par un horodatage de 48 bits écrit sur 50 bits : son
    // premier caractère ne dépasse donc pas 7. D : sans lui, « $ »
    // accepterait un saut de ligne final.
    private const string DEVICE_ID_PATTERN = '/^[0-7][0-9A-HJKMNP-TV-Z]{25}$/D';
    private const string FORMAT_PATTERN = '/^(\d{13})-(\d{4})-([0-7][0-9A-HJKMNP-TV-Z]{25})$/D';

    /**
     * @param int    $milliseconds millisecondes depuis le 1er janvier 1970, en UTC
     * @param int    $counter      départage les modifications d’une même milliseconde
     * @param string $deviceId     ULID de l’appareil qui a produit cet horodatage
     *
     * @throws InvalidHlcException
     */
    public function __construct(
        private int $milliseconds,
        private int $counter,
        private string $deviceId,
    ) {
        if ($milliseconds < 0 || $milliseconds > self::MAX_MILLISECONDS) {
            throw InvalidHlcException::forMilliseconds($milliseconds);
        }
        if ($counter < 0 || $counter > self::MAX_COUNTER) {
            throw InvalidHlcException::forCounter($counter);
        }
        if (1 !== \preg_match(self::DEVICE_ID_PATTERN, $deviceId)) {
            throw InvalidHlcException::forDeviceId($deviceId);
        }
    }

    /**
     * @throws InvalidHlcException
     */
    public static function fromString(string $formattedHlc): self
    {
        if (1 !== \preg_match(self::FORMAT_PATTERN, $formattedHlc, $matches)) {
            throw InvalidHlcException::forFormattedHlc($formattedHlc);
        }

        return new self(
            milliseconds: (int) $matches[1],
            counter: (int) $matches[2],
            deviceId: $matches[3],
        );
    }

    public function getMilliseconds(): int
    {
        return $this->milliseconds;
    }

    public function getCounter(): int
    {
        return $this->counter;
    }

    public function getDeviceId(): string
    {
        return $this->deviceId;
    }

    public function __toString(): string
    {
        return \sprintf('%013d-%04d-%s', $this->milliseconds, $this->counter, $this->deviceId);
    }

    /**
     * Compare par ordre alphabétique, comme le client et PostgreSQL
     * (COLLATE "C") : négatif si ce HLC est le plus ancien.
     */
    public function compareTo(self $otherHlc): int
    {
        return \strcmp((string) $this, (string) $otherHlc);
    }

    public function equals(self $otherHlc): bool
    {
        return (string) $this === (string) $otherHlc;
    }
}
