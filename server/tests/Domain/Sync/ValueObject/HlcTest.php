<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\ValueObject;

use App\Domain\Sync\Exception\InvalidHlcException;
use App\Domain\Sync\ValueObject\Hlc;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class HlcTest extends TestCase
{
    private const string DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';

    public function testIsWrittenOn45CharactersWithZeroPadding(): void
    {
        $hlc = new Hlc(milliseconds: 42, counter: 7, deviceId: self::DEVICE_ID);

        self::assertSame(\sprintf('0000000000042-0007-%s', self::DEVICE_ID), (string) $hlc);
        self::assertSame(45, \strlen((string) $hlc));
    }

    public function testIsReadBackIdentically(): void
    {
        $formattedHlc = \sprintf('1734567890123-0012-%s', self::DEVICE_ID);

        $hlc = Hlc::fromString($formattedHlc);

        self::assertSame(1734567890123, $hlc->getMilliseconds());
        self::assertSame(12, $hlc->getCounter());
        self::assertSame(self::DEVICE_ID, $hlc->getDeviceId());
        self::assertSame($formattedHlc, (string) $hlc);
    }

    #[DataProvider('provideMalformedHlcs')]
    public function testRejectsAMalformedString(string $malformedHlc): void
    {
        $this->expectException(InvalidHlcException::class);

        Hlc::fromString($malformedHlc);
    }

    /**
     * @return iterable<string, array{string}>
     */
    public static function provideMalformedHlcs(): iterable
    {
        yield 'chaîne vide' => [''];
        yield 'horodatage trop court' => [\sprintf('173456789012-0000-%s', self::DEVICE_ID)];
        yield 'compteur trop court' => [\sprintf('1734567890123-000-%s', self::DEVICE_ID)];
        yield 'appareil en minuscules' => [\sprintf('1734567890123-0000-%s', \strtolower(self::DEVICE_ID))];
        yield 'appareil qui n’est pas un ULID' => ['1734567890123-0000-appareil'];
        yield 'appareil commençant au-delà de 7' => ['1734567890123-0000-81JFZ8Q3V2N6R4T7W9X0Y1Z2A3'];
        yield 'séparateur différent' => [\sprintf('1734567890123_0000_%s', self::DEVICE_ID)];
        yield 'saut de ligne final' => [\sprintf("1734567890123-0000-%s\n", self::DEVICE_ID)];
    }

    #[DataProvider('provideOutOfFormatValues')]
    public function testRejectsOutOfFormatValues(int $milliseconds, int $counter, string $deviceId): void
    {
        $this->expectException(InvalidHlcException::class);

        new Hlc(milliseconds: $milliseconds, counter: $counter, deviceId: $deviceId);
    }

    /**
     * @return iterable<string, array{int, int, string}>
     */
    public static function provideOutOfFormatValues(): iterable
    {
        yield 'compteur au-delà de 9999' => [0, 10000, self::DEVICE_ID];
        yield 'compteur négatif' => [0, -1, self::DEVICE_ID];
        yield 'horodatage négatif' => [-1, 0, self::DEVICE_ID];
        yield 'horodatage au-delà de 13 chiffres' => [10000000000000, 0, self::DEVICE_ID];
        yield 'appareil qui n’est pas un ULID' => [0, 0, 'appareil'];
        yield 'appareil commençant au-delà de 7' => [0, 0, 'Z1JFZ8Q3V2N6R4T7W9X0Y1Z2A3'];
    }

    public function testAcceptsTheGreatestUlid(): void
    {
        $hlc = Hlc::fromString('1734567890123-0000-7ZZZZZZZZZZZZZZZZZZZZZZZZZ');

        self::assertSame('7ZZZZZZZZZZZZZZZZZZZZZZZZZ', $hlc->getDeviceId());
    }

    public function testAlphabeticalOrderIsChronologicalOrder(): void
    {
        $chronologicalHlcs = [
            new Hlc(milliseconds: 9, counter: 0, deviceId: self::DEVICE_ID),
            new Hlc(milliseconds: 9, counter: 1, deviceId: self::DEVICE_ID),
            new Hlc(milliseconds: 9, counter: 10, deviceId: self::DEVICE_ID),
            new Hlc(milliseconds: 10, counter: 0, deviceId: self::DEVICE_ID),
            new Hlc(milliseconds: 1734567890123, counter: 0, deviceId: self::DEVICE_ID),
        ];

        for ($index = 1; $index < \count($chronologicalHlcs); ++$index) {
            $earlierHlc = $chronologicalHlcs[$index - 1];
            $laterHlc = $chronologicalHlcs[$index];
            self::assertLessThan(0, \strcmp((string) $earlierHlc, (string) $laterHlc), \sprintf('%s doit précéder %s', $earlierHlc, $laterHlc));
            self::assertLessThan(0, $earlierHlc->compareTo($laterHlc));
        }
    }

    public function testTwoDevicesAtTheSameInstantGiveTwoDifferentHlcs(): void
    {
        $firstDeviceHlc = new Hlc(milliseconds: 5, counter: 0, deviceId: '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3');
        $secondDeviceHlc = new Hlc(milliseconds: 5, counter: 0, deviceId: '01JFZ8Q3V2N6R4T7W9X0Y1Z2A4');

        self::assertFalse($firstDeviceHlc->equals($secondDeviceHlc));
        self::assertLessThan(0, $firstDeviceHlc->compareTo($secondDeviceHlc));
    }

    public function testEqualsAnHlcWithTheSameValues(): void
    {
        $hlc = new Hlc(milliseconds: 5, counter: 3, deviceId: self::DEVICE_ID);

        self::assertTrue($hlc->equals(Hlc::fromString(\sprintf('0000000000005-0003-%s', self::DEVICE_ID))));
    }
}
