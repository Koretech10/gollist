<?php

declare(strict_types=1);

namespace App\Domain\Sync\Factory;

use App\Domain\Sync\Exception\HlcOverflowException;
use App\Domain\Sync\Exception\InvalidHlcException;
use App\Domain\Sync\ValueObject\Hlc;
use Symfony\Component\Clock\ClockInterface;

/**
 * Crée les HLC d’un appareil, selon l’algorithme de l’horloge hybride : même
 * algorithme que HlcFactory du client.
 *
 * Chaque HLC créé est strictement plus grand que le dernier HLC de
 * l’appareil, même si son horloge recule ou retarde sur celle d’un autre
 * appareil : c’est ce qui rend la règle « le plus récent gagne » résistante
 * aux horloges mal réglées.
 *
 * La fabrique ne garde rien d’un appel à l’autre : l’appelant lui donne le
 * dernier HLC de l’appareil, et enregistre celui qu’elle renvoie. null
 * signifie que l’appareil n’a encore aucun HLC.
 */
readonly class HlcFactory
{
    public function __construct(
        private ClockInterface $clock,
        private string $deviceId,
    ) {
    }

    /**
     * HLC d’une modification faite sur cet appareil.
     *
     * @throws HlcOverflowException
     * @throws InvalidHlcException
     */
    public function next(?Hlc $lastHlc): Hlc
    {
        $previousHlc = $this->orInitialHlc($lastHlc);
        $physicalMilliseconds = $this->readPhysicalMilliseconds();

        $milliseconds = $previousHlc->getMilliseconds();
        $counter = $previousHlc->getCounter() + 1;
        if ($physicalMilliseconds > $milliseconds) {
            $milliseconds = $physicalMilliseconds;
            $counter = 0;
        }

        return $this->createHlc($milliseconds, $counter);
    }

    /**
     * Nouveau dernier HLC de l’appareil après réception du HLC d’une
     * modification faite sur un autre appareil, pour que les prochaines
     * modifications locales soient plus récentes.
     *
     * @throws HlcOverflowException
     * @throws InvalidHlcException
     */
    public function receive(?Hlc $lastHlc, Hlc $remoteHlc): Hlc
    {
        $previousHlc = $this->orInitialHlc($lastHlc);
        $localMilliseconds = $previousHlc->getMilliseconds();
        $remoteMilliseconds = $remoteHlc->getMilliseconds();
        $milliseconds = \max($this->readPhysicalMilliseconds(), $localMilliseconds, $remoteMilliseconds);

        $counter = 0;
        if ($milliseconds === $localMilliseconds && $milliseconds === $remoteMilliseconds) {
            $counter = \max($previousHlc->getCounter(), $remoteHlc->getCounter()) + 1;
        } elseif ($milliseconds === $localMilliseconds) {
            $counter = $previousHlc->getCounter() + 1;
        } elseif ($milliseconds === $remoteMilliseconds) {
            $counter = $remoteHlc->getCounter() + 1;
        }

        return $this->createHlc($milliseconds, $counter);
    }

    /**
     * @throws InvalidHlcException
     */
    private function orInitialHlc(?Hlc $lastHlc): Hlc
    {
        if (null === $lastHlc) {
            return new Hlc(milliseconds: 0, counter: 0, deviceId: $this->deviceId);
        }

        return $lastHlc;
    }

    private function readPhysicalMilliseconds(): int
    {
        return (int) $this->clock->now()->format('Uv');
    }

    /**
     * CLAUDE.md §7 : un compteur saturé fait avancer l’horodatage d’une
     * milliseconde, plutôt que de lever une erreur, sauf au-delà de la
     * dernière milliseconde représentable.
     *
     * @throws HlcOverflowException
     * @throws InvalidHlcException
     */
    private function createHlc(int $milliseconds, int $counter): Hlc
    {
        if ($counter > Hlc::MAX_COUNTER) {
            ++$milliseconds;
            $counter = 0;
        }
        if ($milliseconds > Hlc::MAX_MILLISECONDS) {
            throw HlcOverflowException::forMilliseconds($milliseconds);
        }

        return new Hlc(milliseconds: $milliseconds, counter: $counter, deviceId: $this->deviceId);
    }
}
