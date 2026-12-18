<?php

declare(strict_types=1);

namespace App\Domain\Core\ApiResource;

use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Get;
use App\Domain\Core\ApiProvider\HealthProvider;

/**
 * État du serveur : il répond et atteint sa base de données.
 */
#[ApiResource(
    operations: [
        new Get(
            uriTemplate: '/health',
            name: 'api.core.check_health',
            provider: HealthProvider::class,
        ),
    ],
)]
readonly class Health
{
    public const string STATUS_OK = 'ok';

    public function __construct(
        public string $status,
    ) {
    }
}
