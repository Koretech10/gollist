<?php

declare(strict_types=1);

namespace App\Tests\Domain\Sync\Factory;

use App\Domain\Sync\Exception\HlcOverflowException;
use App\Domain\Sync\Factory\HlcFactory;
use App\Domain\Sync\ValueObject\Hlc;
use PHPUnit\Framework\TestCase;
use Symfony\Component\Clock\MockClock;

class HlcFactoryTest extends TestCase
{
    private const string LOCAL_DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2A3';
    private const string REMOTE_DEVICE_ID = '01JFZ8Q3V2N6R4T7W9X0Y1Z2B4';
    private const int START_MILLISECONDS = 1734567890123;

    private HlcFactory $hlcFactory;

    protected function setUp(): void
    {
        $clock = new MockClock(new \DateTimeImmutable('@1734567890.123'));
        $this->hlcFactory = new HlcFactory(clock: $clock, deviceId: self::LOCAL_DEVICE_ID);
    }

    public function testNextTakesTheDeviceTimeWithACounterAtZeroWithoutPreviousHlc(): void
    {
        $hlc = $this->hlcFactory->next(lastHlc: null);

        self::assertSame(\sprintf('%d-0000-%s', self::START_MILLISECONDS, self::LOCAL_DEVICE_ID), (string) $hlc);
    }

    public function testNextIncrementsTheCounterWithinTheSameMillisecond(): void
    {
        $hlc = $this->hlcFactory->next(lastHlc: self::localHlc(self::START_MILLISECONDS, 1));

        self::assertSame(self::START_MILLISECONDS, $hlc->getMilliseconds());
        self::assertSame(2, $hlc->getCounter());
    }

    public function testNextResetsTheCounterWhenTimeMovesOn(): void
    {
        $hlc = $this->hlcFactory->next(lastHlc: self::localHlc(self::START_MILLISECONDS - 1, 4));

        self::assertSame(self::START_MILLISECONDS, $hlc->getMilliseconds());
        self::assertSame(0, $hlc->getCounter());
    }

    public function testNextKeepsGrowingWhenTheDeviceClockGoesBack(): void
    {
        $lastHlc = self::localHlc(self::START_MILLISECONDS + 60000, 0);

        $hlc = $this->hlcFactory->next(lastHlc: $lastHlc);

        self::assertSame(self::START_MILLISECONDS + 60000, $hlc->getMilliseconds());
        self::assertSame(1, $hlc->getCounter());
        self::assertGreaterThan(0, $hlc->compareTo($lastHlc));
    }

    public function testNextCarriesThisDeviceIdEvenAfterARemoteHlc(): void
    {
        $hlc = $this->hlcFactory->next(lastHlc: self::remoteHlc(self::START_MILLISECONDS, 3));

        self::assertSame(self::LOCAL_DEVICE_ID, $hlc->getDeviceId());
        self::assertSame(4, $hlc->getCounter());
    }

    public function testNextMovesOnByOneMillisecondWhenTheCounterExceeds9999(): void
    {
        $lastHlc = self::localHlc(self::START_MILLISECONDS, 9999);

        $hlc = $this->hlcFactory->next(lastHlc: $lastHlc);

        self::assertSame(self::START_MILLISECONDS + 1, $hlc->getMilliseconds());
        self::assertSame(0, $hlc->getCounter());
        self::assertGreaterThan(0, $hlc->compareTo($lastHlc));
    }

    public function testNextRejectsAnHlcBeyondTheLastMillisecond(): void
    {
        $this->expectException(HlcOverflowException::class);

        $this->hlcFactory->next(lastHlc: self::localHlc(Hlc::MAX_MILLISECONDS, Hlc::MAX_COUNTER));
    }

    public function testReceiveCatchesUpWithADeviceWhoseClockIsAhead(): void
    {
        $aheadHlc = self::remoteHlc(self::START_MILLISECONDS + 3600000, 5);

        $lastHlc = $this->hlcFactory->receive(lastHlc: self::localHlc(self::START_MILLISECONDS, 0), remoteHlc: $aheadHlc);

        self::assertSame(self::START_MILLISECONDS + 3600000, $lastHlc->getMilliseconds());
        self::assertSame(6, $lastHlc->getCounter());
        self::assertGreaterThan(0, $this->hlcFactory->next(lastHlc: $lastHlc)->compareTo($aheadHlc));
    }

    public function testReceiveOvertakesARemoteHlcOfTheSameMillisecond(): void
    {
        $lastHlc = $this->hlcFactory->receive(
            lastHlc: self::localHlc(self::START_MILLISECONDS, 1),
            remoteHlc: self::remoteHlc(self::START_MILLISECONDS, 8),
        );

        self::assertSame(self::START_MILLISECONDS, $lastHlc->getMilliseconds());
        self::assertSame(9, $lastHlc->getCounter());
    }

    public function testReceiveKeepsItsLeadOverALateDevice(): void
    {
        $lastHlc = $this->hlcFactory->receive(
            lastHlc: self::localHlc(self::START_MILLISECONDS, 1),
            remoteHlc: self::remoteHlc(self::START_MILLISECONDS - 60000, 9),
        );

        self::assertSame(self::START_MILLISECONDS, $lastHlc->getMilliseconds());
        self::assertSame(2, $lastHlc->getCounter());
    }

    public function testReceiveFollowsTheDeviceTimeWhenItIsTheGreatest(): void
    {
        $lastHlc = $this->hlcFactory->receive(
            lastHlc: self::localHlc(self::START_MILLISECONDS - 10, 0),
            remoteHlc: self::remoteHlc(self::START_MILLISECONDS - 5, 3),
        );

        self::assertSame(self::START_MILLISECONDS, $lastHlc->getMilliseconds());
        self::assertSame(0, $lastHlc->getCounter());
    }

    public function testReceiveAcceptsADeviceWithoutPreviousHlc(): void
    {
        $lastHlc = $this->hlcFactory->receive(lastHlc: null, remoteHlc: self::remoteHlc(self::START_MILLISECONDS, 3));

        self::assertSame(\sprintf('%d-0004-%s', self::START_MILLISECONDS, self::LOCAL_DEVICE_ID), (string) $lastHlc);
    }

    public function testReceiveReachesTheLastRepresentableHlc(): void
    {
        $lastHlc = $this->hlcFactory->receive(lastHlc: null, remoteHlc: self::remoteHlc(Hlc::MAX_MILLISECONDS, Hlc::MAX_COUNTER - 1));

        self::assertSame(\sprintf('9999999999999-9999-%s', self::LOCAL_DEVICE_ID), (string) $lastHlc);
    }

    public function testReceiveRejectsARemoteHlcAtTheLastRepresentableHlc(): void
    {
        $this->expectException(HlcOverflowException::class);

        $this->hlcFactory->receive(lastHlc: null, remoteHlc: self::remoteHlc(Hlc::MAX_MILLISECONDS, Hlc::MAX_COUNTER));
    }

    private static function localHlc(int $milliseconds, int $counter): Hlc
    {
        return new Hlc(milliseconds: $milliseconds, counter: $counter, deviceId: self::LOCAL_DEVICE_ID);
    }

    private static function remoteHlc(int $milliseconds, int $counter): Hlc
    {
        return new Hlc(milliseconds: $milliseconds, counter: $counter, deviceId: self::REMOTE_DEVICE_ID);
    }
}
