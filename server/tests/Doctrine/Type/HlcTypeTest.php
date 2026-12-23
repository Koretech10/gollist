<?php

declare(strict_types=1);

namespace App\Tests\Doctrine\Type;

use App\Doctrine\Type\HlcType;
use App\Domain\Sync\ValueObject\Hlc;
use Doctrine\DBAL\Platforms\PostgreSQLPlatform;
use Doctrine\DBAL\Types\ConversionException;
use PHPUnit\Framework\TestCase;

class HlcTypeTest extends TestCase
{
    private const string FORMATTED_HLC = '1734567890123-0042-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';

    public function testStoresAnHlcInItsFormattedForm(): void
    {
        $databaseValue = new HlcType()->convertToDatabaseValue(Hlc::fromString(self::FORMATTED_HLC), new PostgreSQLPlatform());

        self::assertSame(self::FORMATTED_HLC, $databaseValue);
    }

    public function testReadsAStoredHlc(): void
    {
        $readHlc = new HlcType()->convertToPHPValue(self::FORMATTED_HLC, new PostgreSQLPlatform());

        self::assertInstanceOf(Hlc::class, $readHlc);
        self::assertTrue(Hlc::fromString(self::FORMATTED_HLC)->equals($readHlc));
    }

    public function testRejectsAMalformedStoredHlc(): void
    {
        $this->expectException(ConversionException::class);

        new HlcType()->convertToPHPValue('1734567890123-42-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3', new PostgreSQLPlatform());
    }
}
