import { Component, input } from '@angular/core';

// Wraps a total and shows a hover/focus popover of its parts; with no lines it renders the content alone.
@Component({
  selector: 'app-breakdown',
  template: `
    <span class="breakdown" [class.has-lines]="lines().length > 0" [attr.tabindex]="lines().length ? 0 : null">
      <ng-content />
      @if (lines().length) {
        <span class="breakdown-tip" role="tooltip">
          <span class="breakdown-heading">{{ heading() }}</span>
          @for (line of lines(); track line) {
            <span class="breakdown-line">{{ line }}</span>
          }
        </span>
      }
    </span>
  `,
  styles: `
    .breakdown {
      position: relative;
      display: inline-block;
    }

    .breakdown.has-lines {
      cursor: help;
      text-decoration: underline dotted;
      text-decoration-color: var(--bs-secondary-color);
      text-underline-offset: 0.25em;
    }

    .breakdown-tip {
      position: absolute;
      top: calc(100% + 0.5rem);
      left: 0;
      z-index: 30;
      display: none;
      min-width: 10rem;
      padding: 0.65rem 0.85rem;
      color: var(--bs-body-color);
      background: var(--bs-body-bg);
      border: 1px solid var(--bs-border-color);
      border-top: 3px solid var(--bs-primary);
      border-radius: 0.75rem;
      box-shadow: 0 0.6rem 1.6rem rgba(0, 0, 0, 0.22);
      font-size: 0.9rem;
      font-weight: 500;
      text-align: left;
      text-decoration: none;
      white-space: nowrap;
    }

    .breakdown:hover .breakdown-tip,
    .breakdown:focus-visible .breakdown-tip,
    .breakdown:focus-within .breakdown-tip {
      display: block;
    }

    .breakdown-heading {
      display: block;
      margin-bottom: 0.35rem;
      color: var(--bs-secondary-color);
      font-size: 0.72rem;
      font-weight: 700;
      letter-spacing: 0.06em;
      text-transform: uppercase;
    }

    .breakdown-line {
      display: block;
      padding: 0.1rem 0;
    }
  `,
})
export class Breakdown {
  readonly lines = input<string[]>([]);
  readonly heading = input('Breakdown');
}
