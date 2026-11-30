import { ArgumentsHost, Catch, HttpException, HttpStatus, Logger } from '@nestjs/common';
import { BaseExceptionFilter } from '@nestjs/core';
import { randomUUID } from 'node:crypto';

@Catch()
export class AllExceptionsFilter extends BaseExceptionFilter {
  private readonly logger = new Logger('UnhandledException');

  catch(exception: unknown, host: ArgumentsHost) {
    if (exception instanceof HttpException) {
      return super.catch(exception, host);
    }
    // Messages and stacks (e.g. from the database driver) can contain SQL and parameters, so only the type is logged.
    const reference = randomUUID();
    const name = exception instanceof Error ? exception.constructor.name : typeof exception;
    this.logger.error(`Unhandled ${name} [ref=${reference}]`);
    host
      .switchToHttp()
      .getResponse()
      .status(HttpStatus.INTERNAL_SERVER_ERROR)
      .json({ statusCode: 500, message: 'An unexpected error occurred.', reference });
  }
}
