import { IsIn, IsNotEmpty, IsOptional, IsString, MaxLength } from 'class-validator';

export class CreateAccountDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(50)
  accountName!: string;

  @IsOptional()
  @IsIn(['INVESTOR', 'ANALYST', 'TRADING_HEAD'])
  role?: 'INVESTOR' | 'ANALYST' | 'TRADING_HEAD';
}
