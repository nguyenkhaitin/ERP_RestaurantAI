const rawBaseUrl = (import.meta.env.VITE_API_URL as string | undefined) || 'http://127.0.0.1:8000';

export const API_BASE_URL = rawBaseUrl.replace(/\/+$/, '');
export const API_URL = `${API_BASE_URL}/api`;

export const DEFAULT_HEADERS: Record<string, string> = {
  'ngrok-skip-browser-warning': 'true',
};
