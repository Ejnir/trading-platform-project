import { Module } from '@nestjs/common';
import { JwtAuthGuard } from './jwt-auth.guard';
import { LoginController } from './login.controller';
import { LoginService } from './login.service';

@Module({
  controllers: [LoginController],
  providers: [LoginService, JwtAuthGuard],
  exports: [JwtAuthGuard],
})
export class AuthModule {}
