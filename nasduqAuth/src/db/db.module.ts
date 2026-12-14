import { Global, Module } from '@nestjs/common';
import { drizzle, type NodePgDatabase } from 'drizzle-orm/node-postgres';
import { Pool } from 'pg';

export const DRIZZLE = Symbol('DRIZZLE');
export type Database = NodePgDatabase;

@Global()
@Module({
  providers: [
    {
      provide: DRIZZLE,
      useFactory: (): Database =>
        drizzle(
          new Pool({
            host: process.env.DB_HOST ?? 'localhost',
            port: Number(process.env.DB_PORT ?? 5432),
            database: process.env.DB_NAME ?? 'nasduqdb',
            user: process.env.DB_USER ?? 'postgres',
            password: process.env.DB_PASSWORD,
          }),
        ),
    },
  ],
  exports: [DRIZZLE],
})
export class DbModule {}
