import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Breakdown } from './breakdown';

@Component({
  imports: [Breakdown],
  template: `<app-breakdown [lines]="lines"><b>Total</b></app-breakdown>`,
})
class Host {
  lines: string[] = [];
}

describe('Breakdown', () => {
  it('renders no popover and is not focusable when there is nothing to list', () => {
    const fixture = TestBed.createComponent(Host);
    fixture.detectChanges();

    const root = fixture.nativeElement.querySelector('.breakdown') as HTMLElement;
    expect(root.textContent).toContain('Total');
    expect(root.querySelector('.breakdown-tip')).toBeNull();
    expect(root.hasAttribute('tabindex')).toBe(false);
  });

  it('lists each line in a focusable popover', () => {
    const fixture = TestBed.createComponent(Host);
    fixture.componentInstance.lines = ['$10.00', '£5.00'];
    fixture.detectChanges();

    const root = fixture.nativeElement.querySelector('.breakdown') as HTMLElement;
    expect(root.getAttribute('tabindex')).toBe('0');
    expect(Array.from(root.querySelectorAll('.breakdown-line')).map((e) => e.textContent)).toEqual(['$10.00', '£5.00']);
  });
});
