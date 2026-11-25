import { Module } from '@nestjs/common';
import { JwtAuthGuard } from './jwt-auth.guard';
import { LoginAttemptsService } from './login-attempts.service';
import { LoginController } from './login.controller';
import { LoginService } from './login.service';

@Module({
  controllers: [LoginController],
  providers: [LoginService, LoginAttemptsService, JwtAuthGuard],
  exports: [JwtAuthGuard],
})
export class AuthModule {}
