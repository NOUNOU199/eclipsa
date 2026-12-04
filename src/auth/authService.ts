export type SignInInput = {
  email: string;
  password: string;
};

export type SignUpInput = {
  name: string;
  email: string;
  password: string;
};

export type AuthResult = {
  ok: true;
};

const wait = (ms: number) =>
  new Promise<void>((resolve) => {
    window.setTimeout(resolve, ms);
  });

export const authService = {
  async signIn(input: SignInInput): Promise<AuthResult> {
    await wait(700);
    if (!input.email || !input.password) {
      throw new Error("Missing credentials");
    }
    return { ok: true };
  },

  async signUp(input: SignUpInput): Promise<AuthResult> {
    await wait(900);
    if (!input.name || !input.email || !input.password) {
      throw new Error("Missing registration fields");
    }
    return { ok: true };
  },

  async signInWithGoogle(): Promise<AuthResult> {
    await wait(800);
    return { ok: true };
  },
};
