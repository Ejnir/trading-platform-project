import 'reflect-metadata';
import { ValidationPipe } from '@nestjs/common';
import { HttpAdapterHost, NestFactory } from '@nestjs/core';
import type { NextFunction, Request, Response } from 'express';
import { AllExceptionsFilter } from './all-exceptions.filter';
import { AppModule } from './app.module';
import { getJwtSecret } from './auth/jwt-secret';
import { loadSecretsFromAws } from './config/secrets';

async function bootstrap() {
  await loadSecretsFromAws();
  getJwtSecret();
  const app = await NestFactory.create(AppModule);
  app.use('/auth', (_request: Request, response: Response, next: NextFunction) => {
    response.setHeader('Cache-Control', 'private, no-store, no-cache, max-age=0, must-revalidate');
    response.setHeader('Pragma', 'no-cache');
    response.setHeader('Expires', '0');
    next();
  });
  app.useGlobalFilters(new AllExceptionsFilter(app.get(HttpAdapterHost).httpAdapter));
  app.useGlobalPipes(new ValidationPipe({ whitelist: true }));
  await app.listen(process.env.PORT ?? 3000);
}

bootstrap();
