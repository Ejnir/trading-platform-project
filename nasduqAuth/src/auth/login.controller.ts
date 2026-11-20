import { Body, Controller, Get, HttpCode, HttpStatus, Post, Req, UseGuards } from '@nestjs/common';
import { CreateAccountDto } from './create-account.dto';
import { JwtAuthGuard, type AuthenticatedRequest } from './jwt-auth.guard';
import { LoginDto } from './login.dto';
import { LoginService } from './login.service';
import { RegisterDto } from './register.dto';

@Controller('auth')
export class LoginController {
  constructor(private readonly loginService: LoginService) {}

  @Post('register')
  register(@Body() registerDto: RegisterDto) {
    return this.loginService.register(registerDto);
  }

  @Post('login')
  @HttpCode(HttpStatus.OK)
  login(@Body() loginDto: LoginDto) {
    return this.loginService.login(loginDto.username, loginDto.password);
  }

  @Get('me')
  @UseGuards(JwtAuthGuard)
  me(@Req() request: AuthenticatedRequest) {
    return { username: request.username };
  }

  @Get('accounts')
  @UseGuards(JwtAuthGuard)
  accounts(@Req() request: AuthenticatedRequest) {
    return this.loginService.listAccounts(request.username!);
  }

  @Post('accounts')
  @UseGuards(JwtAuthGuard)
  createAccount(@Req() request: AuthenticatedRequest, @Body() body: CreateAccountDto) {
    return this.loginService.createInvestorAccount(request.username!, body.accountName);
  }
}
