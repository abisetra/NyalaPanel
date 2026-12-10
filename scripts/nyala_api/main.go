// nyala_api: klien kecil untuk API NyalaPanel (login RSA+AES, lalu panggil endpoint).
// Dipakai internal untuk otomasi (install app, cek status tugas).
package main

import (
	"bytes"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"encoding/pem"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/http/cookiejar"
	"net/url"
	"os"
	"strings"
)

func pkcs7Pad(b []byte, size int) []byte {
	n := size - len(b)%size
	return append(b, bytes.Repeat([]byte{byte(n)}, n)...)
}

func encryptPassword(pubPEM string, password string) (string, error) {
	block, _ := pem.Decode([]byte(pubPEM))
	if block == nil {
		return "", errors.New("pem publik tidak valid")
	}
	pubAny, err := x509.ParsePKIXPublicKey(block.Bytes)
	if err != nil {
		return "", err
	}
	pub, ok := pubAny.(*rsa.PublicKey)
	if !ok {
		return "", errors.New("bukan kunci RSA")
	}
	// frontend: aesKey = 32 karakter hex (dipakai sebagai utf-8, jadi 32 byte)
	raw := make([]byte, 16)
	if _, err := rand.Read(raw); err != nil {
		return "", err
	}
	aesKey := hex.EncodeToString(raw)
	keyCipher, err := rsa.EncryptPKCS1v15(rand.Reader, pub, []byte(aesKey))
	if err != nil {
		return "", err
	}
	blockAES, err := aes.NewCipher([]byte(aesKey))
	if err != nil {
		return "", err
	}
	iv := make([]byte, aes.BlockSize)
	if _, err := rand.Read(iv); err != nil {
		return "", err
	}
	plain := pkcs7Pad([]byte(password), aes.BlockSize)
	out := make([]byte, len(plain))
	cipher.NewCBCEncrypter(blockAES, iv).CryptBlocks(out, plain)
	return fmt.Sprintf("%s:%s:%s",
		base64.StdEncoding.EncodeToString(keyCipher),
		base64.StdEncoding.EncodeToString(iv),
		base64.StdEncoding.EncodeToString(out)), nil
}

func mustJSON(v any) []byte { b, _ := json.Marshal(v); return b }

func main() {
	base := os.Getenv("NYALA_BASE")     // mis. http://127.0.0.1:18888
	entrance := os.Getenv("NYALA_ENTRANCE")
	user := os.Getenv("NYALA_USER")
	pass := os.Getenv("NYALA_PASS")
	if base == "" || entrance == "" || user == "" || pass == "" {
		fmt.Fprintln(os.Stderr, "butuh env NYALA_BASE, NYALA_ENTRANCE, NYALA_USER, NYALA_PASS")
		os.Exit(2)
	}
	jar, _ := cookiejar.New(nil)
	client := &http.Client{Jar: jar}

	// 1. buka halaman entrance -> lalu panggil endpoint API agar cookie panel_public_key dipasang
	resp, err := client.Get(base + "/" + entrance)
	if err != nil {
		panic(err)
	}
	body, _ := io.ReadAll(resp.Body)
	resp.Body.Close()
	if resp.StatusCode != 200 {
		fmt.Fprintf(os.Stderr, "entrance HTTP %d\n", resp.StatusCode)
		os.Exit(1)
	}
	// root "/" memasang cookie entrance (dibutuhkan saat login)
	if r, err := client.Get(base + "/"); err == nil {
		io.Copy(io.Discard, r.Body)
		r.Body.Close()
	}
	if pk, err := client.Get(base + "/api/v2/core/auth/setting"); err == nil {
		io.Copy(io.Discard, pk.Body)
		pk.Body.Close()
	}
	u, _ := url.Parse(base)
	pubPEM := ""
	if file := os.Getenv("NYALA_PUBKEY_FILE"); file != "" {
		if b, err := os.ReadFile(file); err == nil {
			pubPEM = string(b)
		}
	}
	var pubB64 string
	for _, c := range jar.Cookies(u) {
		if c.Name == "panel_public_key" {
			pubB64 = c.Value
		}
	}
	if pubPEM == "" {
		if pubB64 == "" {
			fmt.Fprintln(os.Stderr, "kunci publik tidak tersedia", len(body))
			os.Exit(1)
		}
		pubDecoded, err := base64.StdEncoding.DecodeString(pubB64)
		if err != nil {
			fmt.Fprintln(os.Stderr, "decode kunci publik gagal:", err)
			os.Exit(1)
		}
		pubPEM = string(pubDecoded)
	}
	enc, err := encryptPassword(pubPEM, pass)
	if err != nil {
		panic(err)
	}

	// 2. login
	payload := mustJSON(map[string]string{"name": user, "password": enc, "language": "en"})
	loginReq, err := http.NewRequest(http.MethodPost, base+"/api/v2/core/auth/login", bytes.NewReader(payload))
	if err != nil {
		panic(err)
	}
	loginReq.Header.Set("Content-Type", "application/json")
	loginReq.Header.Set("EntranceCode", base64.StdEncoding.EncodeToString([]byte(entrance)))
	resp2, err := client.Do(loginReq)
	if err != nil {
		panic(err)
	}
	loginBody, _ := io.ReadAll(resp2.Body)
	resp2.Body.Close()
	var loginResp struct {
		Code    int    `json:"code"`
		Message string `json:"message"`
	}
	_ = json.Unmarshal(loginBody, &loginResp)
	if loginResp.Code != 200 {
		fmt.Fprintf(os.Stderr, "login gagal: %d %s\n", loginResp.Code, loginResp.Message)
		os.Exit(1)
	}

	// 3. simpan cookie + csrf
	csrf := ""
	for _, c := range jar.Cookies(u) {
		if c.Name == "pcsrftoken" {
			csrf = c.Value
		}
	}
	state := map[string]string{"csrf": csrf}
	for _, c := range jar.Cookies(u) {
		state["cookie_"+c.Name] = c.Value
	}
	out, _ := json.MarshalIndent(state, "", "  ")
	_ = os.WriteFile("/tmp/nyala-state.json", out, 0600)
	fmt.Printf("login OK (csrf=%t, cookies=%d)\n", csrf != "", len(jar.Cookies(u)))

	// 4. opsional: panggil endpoint
	if len(os.Args) >= 3 {
		method := os.Args[1]
		path := os.Args[2]
		bodyArg := ""
		if len(os.Args) >= 4 {
			bodyArg = os.Args[3]
		}
		req, err := http.NewRequest(method, base+path, strings.NewReader(bodyArg))
		if err != nil {
			panic(err)
		}
		req.Header.Set("Content-Type", "application/json")
		if csrf != "" {
			req.Header.Set("X-CSRF-Token", csrf)
		}
		resp3, err := client.Do(req)
		if err != nil {
			panic(err)
		}
		b, _ := io.ReadAll(resp3.Body)
		resp3.Body.Close()
		fmt.Println(string(b))
	}
}
