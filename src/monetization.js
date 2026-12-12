// Ad and purchase hooks. These are stubs: they log and grant the reward immediately
// so the flow can be tested. Replace the bodies with the real ad and store SDKs
// before release, and never ship with the stubs granting paid rewards.
export const monetization = {
  // Resolves { granted: true } when the player finishes a rewarded ad.
  async showRewarded(placement) {
    console.info("[stub] rewarded ad:", placement);
    return { granted: true };
  },

  // Resolves { granted: true } when a purchase completes.
  async purchase(productId) {
    console.info("[stub] purchase:", productId);
    return { granted: false, reason: "not-wired" };
  },
};
