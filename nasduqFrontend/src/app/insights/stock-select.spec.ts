import { ComponentFixture, TestBed } from '@angular/core/testing';
import { StockSelect } from './stock-select';

describe('StockSelect', () => {
  let fixture: ComponentFixture<StockSelect>;
  let component: StockSelect;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [StockSelect] }).compileComponents();
    fixture = TestBed.createComponent(StockSelect);
    fixture.componentRef.setInput('options', ['AAPL', 'MSFT', 'AMZN']);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('filters options by the search text, ignoring case', () => {
    component.query.set('am');
    expect(component.filtered()).toEqual(['AMZN']);
  });

  it('emits the chosen stock and closes the menu', () => {
    const emitted: string[] = [];
    component.valueChange.subscribe((v) => emitted.push(v));
    component.toggle();
    component.query.set('ms');
    component.selectFirst();
    expect(emitted).toEqual(['MSFT']);
    expect(component.open()).toBe(false);
  });
});
