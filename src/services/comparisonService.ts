/**
 * TODO: replace with the real site-comparison backend. This stub only
 * acknowledges that a frozen request was handed over for comparison.
 */
export const comparisonService = {
  async start(requestId: string): Promise<{ requestId: string }> {
    await new Promise((resolve) => window.setTimeout(resolve, 400));
    return { requestId };
  },
};
