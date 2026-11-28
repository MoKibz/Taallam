import { handleChildLogin } from "./index.ts";

type Scenario = {
  failLink?: boolean;
  failBind?: boolean;
  failFinish?: boolean;
  profile?: boolean;
};
function fixture(scenario: Scenario) {
  let leased = false, used = false, profile = !!scenario.profile;
  const calls: string[] = [];
  const client = {
    rpc(name: string) {
      calls.push(name);
      if (name === "reserve_device_code") {
        return {
          maybeSingle: () =>
            Promise.resolve({
              data: used || leased ? null : (leased = true, {
                operation: "lease",
                student_id: "pupil",
                profile_id: profile ? "child" : null,
              }),
              error: null,
            }),
        };
      }
      if (name === "release_device_code") {
        leased = false;
        return Promise.resolve({ error: null });
      }
      if (name === "bind_child_login") {
        profile = true;
        return Promise.resolve({ error: scenario.failBind ? {} : null });
      }
      if (name === "finish_device_code") {
        if (scenario.failFinish) {
          return Promise.resolve({ error: {}, data: null });
        }
        used = true;
        leased = false;
        return Promise.resolve({ error: null, data: true });
      }
      throw new Error(`Unexpected RPC ${name}`);
    },
    auth: {
      admin: {
        getUserById: () =>
          Promise.resolve({
            data: { user: { email: "child@madrasa.invalid" } },
            error: null,
          }),
        createUser: () =>
          Promise.resolve({ data: { user: { id: "child" } }, error: null }),
        generateLink: () =>
          Promise.resolve(
            scenario.failLink
              ? { error: {}, data: {} }
              : { error: null, data: { properties: { hashed_token: "hash" } } },
          ),
      },
    },
  };
  return { client: client as never, calls };
}
const request = () =>
  new Request("http://local", {
    method: "POST",
    body: JSON.stringify({ code: "ABCDEF123456" }),
  });

for (const field of ["failLink", "failBind", "failFinish"] as const) {
  Deno.test(`${field} releases the code for a retry`, async () => {
    const scenario: Scenario = { [field]: true };
    const { client, calls } = fixture(scenario);
    const failed = await handleChildLogin(request(), client);
    if (failed.status !== 503 || !calls.includes("release_device_code")) {
      throw new Error("Failure did not release reservation");
    }
    scenario[field] = false;
    const retry = await handleChildLogin(request(), client);
    if (retry.status !== 200 || (await retry.json()).token_hash !== "hash") {
      throw new Error("Retry failed");
    }
    const replay = await handleChildLogin(request(), client);
    if (replay.status !== 400) throw new Error("Used code was accepted twice");
  });
}
Deno.test("existing child receives a link without creating another account", async () => {
  const { client, calls } = fixture({ profile: true });
  const result = await handleChildLogin(request(), client);
  if (result.status !== 200 || calls.includes("bind_child_login")) {
    throw new Error("Existing child was not reused");
  }
});
