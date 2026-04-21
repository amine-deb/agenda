import { useState } from "react";
import { useNavigate } from "react-router-dom";
import { useMutation } from "@tanstack/react-query";
import { authApi } from "../utils/api";
import { useAuthStore } from "../store/authStore";
import clsx from "clsx";

export function RegisterPage() {
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [error, setError] = useState("");
  const navigate = useNavigate();
  const setAuth = useAuthStore((s) => s.setAuth);

  const registerMutation = useMutation({
    mutationFn: () => authApi.register({ name, email, password }),
    onSuccess: (res) => {
      setAuth(res.data.token, res.data.user);
      navigate("/");
    },
    onError: (err: any) => {
      setError(err.response?.data?.error || "Registration failed");
    },
  });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError("");

    if (!name || !email || !password || !confirmPassword) {
      setError("Please fill in all fields");
      return;
    }
    if (password.length < 8) {
      setError("Password must be at least 8 characters");
      return;
    }
    if (password !== confirmPassword) {
      setError("Passwords do not match");
      return;
    }

    registerMutation.mutate();
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-ink-50 via-white to-accent-50 flex items-center justify-center px-4">
      <div className="w-full max-w-md animate-slide-up">
        {/* Header */}
        <div className="text-center mb-8">
          <div className="text-4xl font-display font-bold bg-gradient-to-r from-accent to-accent-light bg-clip-text text-transparent mb-2">
            agenda
          </div>
          <p className="text-ink-600">Create your calendar account</p>
        </div>

        {/* Form */}
        <form
          onSubmit={handleSubmit}
          className={clsx(
            "bg-white rounded-2xl shadow-xl p-8 border border-ink-100",
            "backdrop-blur-md"
          )}
        >
          {error && (
            <div className="mb-6 p-4 bg-rose-50 border border-rose-200 rounded-lg text-rose-700 text-sm animate-fade-in">
              {error}
            </div>
          )}

          <div className="mb-5">
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Full Name
            </label>
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="John Doe"
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent",
                "transition-all duration-200 text-ink-900 placeholder-ink-400"
              )}
            />
          </div>

          <div className="mb-5">
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Email Address
            </label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="you@example.com"
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent",
                "transition-all duration-200 text-ink-900 placeholder-ink-400"
              )}
            />
          </div>

          <div className="mb-5">
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Password
            </label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••"
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent",
                "transition-all duration-200 text-ink-900 placeholder-ink-400"
              )}
            />
            <p className="text-xs text-ink-500 mt-2">Min 8 characters</p>
          </div>

          <div className="mb-6">
            <label className="block text-sm font-medium text-ink-700 mb-2">
              Confirm Password
            </label>
            <input
              type="password"
              value={confirmPassword}
              onChange={(e) => setConfirmPassword(e.target.value)}
              placeholder="••••••••"
              className={clsx(
                "w-full px-4 py-3 rounded-lg border border-ink-200 bg-ink-50",
                "focus:outline-none focus:ring-2 focus:ring-accent focus:border-transparent",
                "transition-all duration-200 text-ink-900 placeholder-ink-400"
              )}
            />
          </div>

          <button
            type="submit"
            disabled={registerMutation.isPending}
            className={clsx(
              "w-full py-3 rounded-lg font-semibold transition-all duration-200",
              "bg-gradient-to-r from-accent to-accent-light text-white",
              "hover:shadow-lg hover:scale-105 disabled:opacity-70",
              "active:scale-95"
            )}
          >
            {registerMutation.isPending ? "Creating account…" : "Create Account"}
          </button>

          <p className="text-center text-ink-600 text-sm mt-6">
            Already have an account?{" "}
            <button
              type="button"
              onClick={() => navigate("/login")}
              className="text-accent font-semibold hover:underline"
            >
              Sign in
            </button>
          </p>
        </form>
      </div>
    </div>
  );
}
