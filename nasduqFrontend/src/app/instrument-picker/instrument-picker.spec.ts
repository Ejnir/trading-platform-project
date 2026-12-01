import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { InstrumentPicker } from './instrument-picker';

describe('InstrumentPicker', () => {
  let fixture: ComponentFixture<InstrumentPicker>;
  let component: InstrumentPicker;
  let httpTesting: HttpTestingController;
  const marketId = 'a0a80123-4567-489a-8abc-1234567890ab';

  const instruments = [
    {
      instrumentId: 'c0a80123-4567-489a-8abc-1234567890ab',
      symbol: 'NQDX',
      exchangeName: 'NasDuq Exchange',
      companyName: 'Acme Holdings',
      assetClass: 'EQUITY',
      currency: 'USD',
      latestPrice: 67,
    },
    {
      instrumentId: 'd0a80123-4567-489a-8abc-1234567890ab',
      symbol: 'NQDX',
      exchangeName: 'City Bond Market',
      companyName: 'Acme Holdings',
      assetClass: 'EQUITY',
      currency: 'GBP',
      latestPrice: null,
    },
    {
      instrumentId: 'e0a80123-4567-489a-8abc-1234567890ab',
      symbol: 'BOND1',
      exchangeName: 'City Bond Market',
      companyName: null,
      assetClass: 'BOND',
      currency: 'GBP',
      latestPrice: 42,
    },
  ];

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [InstrumentPicker],
      providers: [provideHttpClient(), provideHttpClientTesting()],
    }).compileComponents();

    httpTesting = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(InstrumentPicker);
    component = fixture.componentInstance;
    fixture.detectChanges();
    httpTesting.expectOne('/markets').flush([{ marketId, marketSymbol: 'US' }]);
    await fixture.whenStable();
  });

  afterEach(() => httpTesting.verify());

  it('filters the loaded list as the search term changes', () => {
    component.selectMarket(marketId);
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush(instruments);

    component.searchTerm = 'nasduq';
    expect(component.filteredInstruments.map((instrument) => instrument.exchangeName)).toEqual(['NasDuq Exchange']);

    component.searchTerm = 'nqdx';
    expect(component.filteredInstruments).toHaveLength(2);

    component.searchTerm = 'acme';
    expect(component.filteredInstruments).toHaveLength(2);

    component.searchTerm = 'bond';
    expect(component.filteredInstruments.map((instrument) => instrument.symbol)).toEqual(['NQDX', 'BOND1']);
  });

  it('shows all market instruments in the dropdown when focused with an empty query', () => {
    component.selectMarket(marketId);
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush(instruments);
    fixture.detectChanges();

    const search = fixture.nativeElement.querySelector('#instrument-search') as HTMLInputElement;
    search.focus();
    fixture.detectChanges();

    expect(component.filteredInstruments).toHaveLength(instruments.length);
    expect(fixture.nativeElement.querySelectorAll('#instrument-results .instrument-result')).toHaveLength(instruments.length);
    expect(fixture.nativeElement.querySelector('#instrument-results').getAttribute('role')).toBe('listbox');

    search.blur();
    fixture.detectChanges();
    expect(fixture.nativeElement.querySelector('#instrument-results')).toBeNull();
  });

  it('emits the selected instrument ID and shows its details', () => {
    let selected: { instrumentId: string; marketId: string } | null = null;
    component.instrumentSelected.subscribe((selection) => (selected = selection));
    component.selectMarket(marketId);
    httpTesting.expectOne(`/markets/${marketId}/instruments`).flush(instruments);

    component.selectInstrument(instruments[0]);
    fixture.detectChanges();

    expect(selected).toEqual({ instrumentId: instruments[0].instrumentId, marketId });
    expect(component.selectedInstrument?.exchangeName).toBe('NasDuq Exchange');
    const selectedCard = fixture.nativeElement.querySelector('.selected-instrument') as HTMLElement;
    expect(selectedCard.querySelector('.latest-price')).toBeNull();
    expect(selectedCard.querySelector('.instrument-title .asset-badge')?.textContent?.trim()).toBe('EQUITY');
    expect(selectedCard.querySelector('.selected-actions .change-instrument')?.textContent?.trim()).toBe('Change Instrument');
    expect(selectedCard.querySelector('.selected-caption')).toBeNull();
  });
});