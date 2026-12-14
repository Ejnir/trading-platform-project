import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { NgIcon, provideIcons } from '@ng-icons/core';
import {
  bootstrapGraphUp,
  bootstrapWallet2,
  bootstrapClockHistory,
  bootstrapBarChartLine,
  bootstrapPeople,
} from '@ng-icons/bootstrap-icons';

@Component({
  imports: [RouterLink, NgIcon],
  providers: [provideIcons({ bootstrapGraphUp, bootstrapWallet2, bootstrapClockHistory, bootstrapBarChartLine, bootstrapPeople })],
  selector: 'app-welcome',
  styleUrl: './welcome.css',
  templateUrl: './welcome.html',
})
export class Welcome {
  features = [
    {
      icon: 'bootstrapGraphUp',
      title: 'Trade stocks and ETFs',
      description: 'Place buy and sell orders on stocks and ETFs in just a few steps.',
    },
    {
      icon: 'bootstrapWallet2',
      title: 'View portfolio holdings',
      description: 'See everything you own and how each position is performing in one place.',
    },
    {
      icon: 'bootstrapBarChartLine',
      title: 'Monitor market data',
      description: 'Follow live prices and market movements to stay ahead of the trend.',
    },
    {
      icon: 'bootstrapClockHistory',
      title: 'Track orders',
      description: 'Review pending, filled and past orders with a clear history.',
    },
    {
      icon: 'bootstrapPeople',
      title: 'Manage multiple accounts',
      description: 'Keep separate accounts for different goals, each with its own holdings and orders.',
    },
  ];
}
