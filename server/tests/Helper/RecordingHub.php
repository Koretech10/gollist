<?php

declare(strict_types=1);

namespace App\Tests\Helper;

use Symfony\Component\Mercure\HubInterface;
use Symfony\Component\Mercure\Jwt\TokenFactoryInterface;
use Symfony\Component\Mercure\ProtocolVersion;
use Symfony\Component\Mercure\Update;

/**
 * Hub des tests, déclaré dans config/services.yaml : il garde les messages
 * publiés au lieu de les diffuser, et peut simuler une panne.
 */
class RecordingHub implements HubInterface
{
    /** @var list<Update> */
    private array $publishedUpdates = [];

    private bool $isDown = false;

    public function __construct(
        private readonly HubInterface $decoratedHub,
    ) {
    }

    public function publish(Update $update): string
    {
        if ($this->isDown) {
            throw new \RuntimeException('Le hub est en panne.');
        }
        $this->publishedUpdates[] = $update;

        return 'recorded-update';
    }

    /**
     * @return list<Update>
     */
    public function getPublishedUpdates(): array
    {
        return $this->publishedUpdates;
    }

    public function breakDown(): void
    {
        $this->isDown = true;
    }

    public function getPublicUrl(): string
    {
        return $this->decoratedHub->getPublicUrl();
    }

    public function getFactory(): ?TokenFactoryInterface
    {
        return $this->decoratedHub->getFactory();
    }

    public function getProtocolVersion(): ProtocolVersion
    {
        return $this->decoratedHub->getProtocolVersion();
    }

    public function getCookieName(): string
    {
        return $this->decoratedHub->getCookieName();
    }
}
