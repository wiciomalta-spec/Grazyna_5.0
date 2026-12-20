import { describe, expect, it } from 'vitest';
import { RuntimeKernel } from './RuntimeKernel';
import { capabilityRegistry } from './CapabilityRegistry';

describe('RuntimeKernel resource and connectivity policy', () => {
  const kernel = new RuntimeKernel();

  it('prefers portable mode offline, even on powerful hardware', () => {
    expect(kernel.recommend(32, 16, false)).toBe('portable');
  });

  it('uses minimal mode if memory is constrained', () => {
    expect(kernel.recommend(2, 16, true)).toBe('minimal');
  });

  it('uses minimal mode if CPU cores are constrained', () => {
    expect(kernel.recommend(32, 2, true)).toBe('minimal');
  });

  it('allows turbo at the documented resource threshold', () => {
    expect(kernel.recommend(8, 8, true)).toBe('turbo');
  });

  it('does not request turbo if only one resource meets the threshold', () => {
    expect(kernel.recommend(8, 4, true)).toBe('autonomous');
    expect(kernel.recommend(4, 8, true)).toBe('autonomous');
  });
});

describe('CapabilityRegistry', () => {
  it('exposes unique capability identifiers and a portable fallback', () => {
    const capabilities = capabilityRegistry.list();
    expect(new Set(capabilities.map(item => item.id)).size).toBe(capabilities.length);
    expect(capabilities.find(item => item.id === 'portable-mode')).toMatchObject({
      enabled: true,
      source: 'fallback',
    });
  });

  it('changes only the targeted capability, restoring its original state afterward', () => {
    const before = capabilityRegistry.list().map(item => ({ ...item }));
    const target = before.find(item => item.id === 'realtime-sync');
    if (!target) throw new Error('Missing realtime-sync capability');
    try {
      capabilityRegistry.setEnabled(target.id, !target.enabled);
      expect(capabilityRegistry.list()).toEqual(before.map(item =>
        item.id === target.id ? { ...item, enabled: !item.enabled } : item));
    } finally {
      capabilityRegistry.setEnabled(target.id, target.enabled);
    }
    expect(capabilityRegistry.list()).toEqual(before);
  });
});
