<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

/**
 * Revoked mobile API tokens (POST /api/logout, POST /api/token/refresh).
 * Rows can be deleted once expires_at has passed. Without this table the API
 * falls back to the cache for revocations.
 */
class CreateApiTokenRevocationsTable extends Migration
{
    public function up()
    {
        $this->forge->addField([
            'jti' => [
                'type'       => 'VARCHAR',
                'constraint' => 64,
            ],
            'expires_at' => [
                'type' => 'DATETIME',
            ],
            'created_at' => [
                'type' => 'DATETIME',
                'null' => true,
            ],
        ]);
        $this->forge->addKey('jti', true);
        $this->forge->addKey('expires_at');
        $this->forge->createTable('api_token_revocations', true);
    }

    public function down()
    {
        $this->forge->dropTable('api_token_revocations', true);
    }
}
