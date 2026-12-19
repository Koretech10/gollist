<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\Util;

use App\Domain\Sync\Enum\FieldResolution;
use App\Domain\Sync\Util\FieldResolver;
use App\Domain\Sync\ValueObject\Hlc;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class FieldResolverTest extends TestCase
{
    private const string PHONE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string LAPTOP_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';

    #[DataProvider('provideHlcPairs')]
    public function testKeepsTheMostRecentModification(string $currentHlc, string $incomingHlc, FieldResolution $expectedResolution): void
    {
        $fieldResolver = new FieldResolver();

        $resolution = $fieldResolver->resolve(
            currentHlc: Hlc::fromString($currentHlc),
            incomingHlc: Hlc::fromString($incomingHlc),
        );

        self::assertSame($expectedResolution, $resolution);
    }

    /**
     * @return iterable<string, array{string, string, FieldResolution}>
     */
    public static function provideHlcPairs(): iterable
    {
        yield 'milliseconde plus récente' => [\sprintf('1734567890123-0005-%s', self::LAPTOP_ID), \sprintf('1734567890124-0000-%s', self::PHONE_ID), FieldResolution::APPLY];
        yield 'milliseconde plus ancienne' => [\sprintf('1734567890124-0000-%s', self::PHONE_ID), \sprintf('1734567890123-0005-%s', self::LAPTOP_ID), FieldResolution::KEEP_CURRENT];
        yield 'même milliseconde, compteur plus grand' => [\sprintf('1734567890123-0001-%s', self::LAPTOP_ID), \sprintf('1734567890123-0002-%s', self::PHONE_ID), FieldResolution::APPLY];
        yield 'même milliseconde, compteur plus petit' => [\sprintf('1734567890123-0002-%s', self::PHONE_ID), \sprintf('1734567890123-0001-%s', self::LAPTOP_ID), FieldResolution::KEEP_CURRENT];
        yield 'même milliseconde et même compteur, appareil plus grand' => [\sprintf('1734567890123-0000-%s', self::PHONE_ID), \sprintf('1734567890123-0000-%s', self::LAPTOP_ID), FieldResolution::APPLY];
        yield 'même milliseconde et même compteur, appareil plus petit' => [\sprintf('1734567890123-0000-%s', self::LAPTOP_ID), \sprintf('1734567890123-0000-%s', self::PHONE_ID), FieldResolution::KEEP_CURRENT];
        yield 'même HLC, modification reçue deux fois' => [\sprintf('1734567890123-0000-%s', self::PHONE_ID), \sprintf('1734567890123-0000-%s', self::PHONE_ID), FieldResolution::KEEP_CURRENT];
    }
}
