/** Minimal placeholder Worker for marknyon-com-ci-pilot (CI-only Workers Builds; not served in production). */
export default {
  async fetch() {
    return new Response("marknyon.com CI pilot", { status: 200 });
  },
};