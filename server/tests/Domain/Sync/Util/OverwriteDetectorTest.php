<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\Util;

use App\Domain\Sync\Enum\OverwriteDetection;
use App\Domain\Sync\Util\FieldResolver;
use App\Domain\Sync\Util\OverwriteDetector;
use App\Domain\Sync\ValueObject\FieldWrite;
use App\Domain\Sync\ValueObject\Hlc;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class OverwriteDetectorTest extends TestCase
{
    private const string INITIAL_HLC = '1734567800000-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string PHONE_HLC = '1734567890123-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string LAPTOP_HLC = '1734567890456-0000-01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';

    #[DataProvider('provideWrites')]
    public function testFindsTheOverwrittenWrite(
        FieldWrite $currentWrite,
        FieldWrite $incomingWrite,
        string $incomingPreviousHlc,
        OverwriteDetection $expectedDetection,
    ): void {
        $overwriteDetector = new OverwriteDetector(new FieldResolver());

        $detection = $overwriteDetector->detect(
            currentWrite: $currentWrite,
            incomingWrite: $incomingWrite,
            incomingPreviousHlc: Hlc::fromString($incomingPreviousHlc),
        );

        self::assertSame($expectedDetection, $detection);
    }

    /**
     * @return iterable<string, array{FieldWrite, FieldWrite, string, OverwriteDetection}>
     */
    public static function provideWrites(): iterable
    {
        yield 'modification reçue plus récente et concurrente' => [
            self::createWrite('1 L lait', self::PHONE_HLC, 'alice'),
            self::createWrite('1 pack lait', self::LAPTOP_HLC, 'bob'),
            self::INITIAL_HLC,
            OverwriteDetection::INCOMING_OVERWRITES_CURRENT,
        ];
        yield 'valeur détenue plus récente et concurrente' => [
            self::createWrite('1 pack lait', self::LAPTOP_HLC, 'bob'),
            self::createWrite('1 L lait', self::PHONE_HLC, 'alice'),
            self::INITIAL_HLC,
            OverwriteDetection::CURRENT_OVERWRITES_INCOMING,
        ];
        yield 'valeur détenue reçue avant la modification' => [
            self::createWrite('1 L lait', self::PHONE_HLC, 'alice'),
            self::createWrite('1 pack lait', self::LAPTOP_HLC, 'bob'),
            self::PHONE_HLC,
            OverwriteDetection::NO_OVERWRITE,
        ];
        yield 'même auteur sur deux appareils' => [
            self::createWrite('1 L lait', self::PHONE_HLC, 'alice'),
            self::createWrite('1 pack lait', self::LAPTOP_HLC, 'alice'),
            self::INITIAL_HLC,
            OverwriteDetection::NO_OVERWRITE,
        ];
        yield 'même valeur écrite par deux auteurs' => [
            self::createWrite(true, self::PHONE_HLC, 'alice'),
            self::createWrite(true, self::LAPTOP_HLC, 'bob'),
            self::INITIAL_HLC,
            OverwriteDetection::NO_OVERWRITE,
        ];
    }

    private static function createWrite(string|bool $value, string $hlc, string $author): FieldWrite
    {
        return new FieldWrite($value, Hlc::fromString($hlc), $author);
    }
}
