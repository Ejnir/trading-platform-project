import { IsEmail, IsIn, IsNotEmpty, IsOptional, IsString, IsUUID, MaxLength, MinLength } from 'class-validator';

export class ChangePasswordDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(72)
  currentPassword!: string;

  @IsString()
  @MinLength(8)
  @MaxLength(72)
  newPassword!: string;
}

export class UpdateProfileDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(50)
  username!: string;

  @IsEmail()
  email!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(72)
  currentPassword!: string;
}

export const CURRENCIES = ['USD', 'GBP', 'INR'] as const;

export class UpdateSettingsDto {
  @IsIn(CURRENCIES)
  defaultCurrency!: (typeof CURRENCIES)[number];

  @IsOptional()
  @IsUUID()
  defaultMarketId?: string | null;
}
