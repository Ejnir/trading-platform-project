import { Body, Controller, Delete, Get, HttpCode, HttpStatus, Param, ParseUUIDPipe, Post, Put, Req, UseGuards } from '@nestjs/common';
import { CreateAccountDto } from './create-account.dto';
import { CreateUserDto } from './create-user.dto';
import { JwtAuthGuard, JwtRefreshGuard, type AuthenticatedRequest } from './jwt-auth.guard';
import { LoginDto } from './login.dto';
import { LoginService } from './login.service';
import { ChangePasswordDto, UpdateProfileDto, UpdateSettingsDto } from './profile.dto';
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
  login(@Body() loginDto: LoginDto, @Req() request: AuthenticatedRequest) {
    return this.loginService.login(loginDto.username, loginDto.password, request.ip ?? 'unknown');
  }

  @Post('refresh')
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtRefreshGuard)
  refresh(@Req() request: AuthenticatedRequest, @Body('background') background?: unknown) {
    return this.loginService.refresh(request.username!, background === true ? request.activityAt : undefined);
  }

  @Get('me')
  @UseGuards(JwtAuthGuard)
  me(@Req() request: AuthenticatedRequest) {
    return { username: request.username };
  }

  @Get('profile')
  @UseGuards(JwtAuthGuard)
  profile(@Req() request: AuthenticatedRequest) {
    return this.loginService.getProfile(request.username!);
  }

  @Put('profile')
  @UseGuards(JwtAuthGuard)
  updateProfile(@Req() request: AuthenticatedRequest, @Body() body: UpdateProfileDto) {
    return this.loginService.updateProfile(request.username!, body);
  }

  @Put('password')
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  changePassword(@Req() request: AuthenticatedRequest, @Body() body: ChangePasswordDto) {
    return this.loginService.changePassword(request.username!, body.currentPassword, body.newPassword);
  }

  @Get('settings')
  @UseGuards(JwtAuthGuard)
  settings(@Req() request: AuthenticatedRequest) {
    return this.loginService.getSettings(request.username!);
  }

  @Put('settings')
  @UseGuards(JwtAuthGuard)
  updateSettings(@Req() request: AuthenticatedRequest, @Body() body: UpdateSettingsDto) {
    return this.loginService.updateSettings(request.username!, body);
  }

  @Get('accounts')
  @UseGuards(JwtAuthGuard)
  accounts(@Req() request: AuthenticatedRequest) {
    return this.loginService.listAccounts(request.username!);
  }

  @Post('accounts')
  @UseGuards(JwtAuthGuard)
  createAccount(@Req() request: AuthenticatedRequest, @Body() body: CreateAccountDto) {
    return this.loginService.createAccount(request.username!, body.accountName, body.role);
  }

  @Get('users')
  @UseGuards(JwtAuthGuard)
  users(@Req() request: AuthenticatedRequest) {
    return this.loginService.listUsers(request.username!);
  }

  @Post('users')
  @UseGuards(JwtAuthGuard)
  createUser(@Req() request: AuthenticatedRequest, @Body() body: CreateUserDto) {
    return this.loginService.createUser(request.username!, body);
  }

  @Delete('users/:userId')
  @HttpCode(HttpStatus.NO_CONTENT)
  @UseGuards(JwtAuthGuard)
  deleteUser(@Req() request: AuthenticatedRequest, @Param('userId', ParseUUIDPipe) userId: string) {
    return this.loginService.deleteUser(request.username!, userId);
  }
}
