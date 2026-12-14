import { IsBoolean, IsEmail, IsIn, IsInt, IsNotEmpty, IsOptional, IsString, IsUUID, Max, MaxLength, Min, MinLength } from 'class-validator';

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

  @IsOptional()
  @IsBoolean()
  jumpscares?: boolean;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(86399)
  jumpscareMinDelaySeconds?: number;

  @IsOptional()
  @IsInt()
  @Min(2)
  @Max(86400)
  jumpscareMaxDelaySeconds?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(100)
  volume?: number;

  @IsOptional()
  @IsBoolean()
  muted?: boolean;
}
