<?php

declare(strict_types=1);

namespace App\Tests\Shared\Scenario\Sync;

use App\Domain\Sync\Exception\HlcOverflowException;
use App\Domain\Sync\Exception\InvalidHlcException;
use App\Domain\Sync\Factory\HlcFactory;
use App\Domain\Sync\ValueObject\Hlc;
use App\Tests\Helper\SharedScenarioReader;
use App\Tests\Helper\ValueObject\JsonScenario;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;
use Symfony\Component\Clock\MockClock;

/**
 * Joue les scénarios partagés de shared/scenarios/sync/hlc/, dont le format
 * est décrit dans shared/scenarios/README.md. Le client joue les mêmes
 * fichiers : les deux HlcFactory doivent donner les mêmes HLC.
 */
class HlcExchangeScenarioTest extends TestCase
{
    /**
     * @return iterable<string, array{JsonScenario}>
     */
    public static function provideScenarios(): iterable
    {
        return SharedScenarioReader::provideScenarios('sync/hlc');
    }

    #[DataProvider('provideScenarios')]
    public function testFollowsTheSharedScenario(JsonScenario $scenario): void
    {
        /** @var array<string, string> $deviceIds */
        $deviceIds = [];
        /** @var array<string, ?Hlc> $lastHlcs */
        $lastHlcs = [];
        foreach ($scenario->getObjectsByName('devices') as $deviceName => $device) {
            $deviceIds[$deviceName] = $device->getString('deviceId');
            $formattedLastHlc = $device->getNullableString('lastHlc');
            $lastHlcs[$deviceName] = null === $formattedLastHlc ? null : Hlc::fromString($formattedLastHlc);
        }

        foreach ($scenario->getObjectList('steps') as $step) {
            $stepContext = $step->getContext();
            $deviceName = $step->getString('device');
            if (!\array_key_exists($deviceName, $deviceIds)) {
                self::fail(\sprintf('%s : appareil « %s » inconnu.', $stepContext, $deviceName));
            }

            $clockMilliseconds = $step->getInt('clockMilliseconds');
            $clock = new MockClock(new \DateTimeImmutable(\sprintf('@%d.%03d', \intdiv($clockMilliseconds, 1000), $clockMilliseconds % 1000)));
            $hlcFactory = new HlcFactory(clock: $clock, deviceId: $deviceIds[$deviceName]);

            $obtainedHlc = null;
            $obtainedError = null;
            try {
                $obtainedHlc = self::playAction($hlcFactory, $lastHlcs[$deviceName], $step);
            } catch (HlcOverflowException) {
                $obtainedError = 'hlcOverflow';
            } catch (InvalidHlcException) {
                $obtainedError = 'invalidHlc';
            }

            if ($step->has('expectedError')) {
                self::assertSame($step->getString('expectedError'), $obtainedError, $stepContext);
                continue;
            }

            self::assertNull($obtainedError, $stepContext);
            self::assertNotNull($obtainedHlc, $stepContext);
            self::assertSame($step->getString('expectedHlc'), (string) $obtainedHlc, $stepContext);
            $lastHlcs[$deviceName] = $obtainedHlc;
        }
    }

    /**
     * @throws HlcOverflowException
     * @throws InvalidHlcException
     */
    private static function playAction(HlcFactory $hlcFactory, ?Hlc $lastHlc, JsonScenario $step): Hlc
    {
        $action = $step->getString('action');

        return match ($action) {
            'next' => $hlcFactory->next(lastHlc: $lastHlc),
            'receive' => $hlcFactory->receive(
                lastHlc: $lastHlc,
                remoteHlc: Hlc::fromString($step->getString('remoteHlc')),
            ),
            default => self::fail(\sprintf('%s : action « %s » inconnue.', $step->getContext(), $action)),
        };
    }
}
