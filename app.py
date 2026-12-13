import os
from flask import Flask, render_template, request, jsonify, session
from supabase import create_client, Client
from werkzeug.security import generate_password_hash, check_password_hash
from typing import Any, cast

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "kunci-rahasia-velonce-2026")

# Konfigurasi Supabase
SUPABASE_URL = "https://cbtyddcvxzpvmpwmdnhg.supabase.co"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNidHlkZGN2eHpwdm1wd21kbmhnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYwMzg5NDUsImV4cCI6MjExMTYxNDk0NX0.AadAOcBB4ad22AQ3iZjPg38mXhU7MEUXJ-rLyJjwpQ8"

supabase: Any = None
if SUPABASE_URL and SUPABASE_KEY:
    try:
        supabase = create_client(SUPABASE_URL, SUPABASE_KEY)
    except Exception as e:
        print(f"Gagal inisialisasi Supabase: {e}")

@app.route('/')
def index():
    return render_template('index.html')

# --- AUTH ROUTES ---
@app.route('/api/auth/register', methods=['POST'])
def register():
    if not supabase:
        return jsonify({'error': 'Koneksi database Supabase belum terkonfigurasi.'}), 500
    
    data = request.json or {}
    email = data.get('email')
    password = data.get('password')
    name = data.get('name', 'Usaha Baru')

    if not email or not password:
        return jsonify({'error': 'Email dan password wajib diisi'}), 400

    hashed_password = generate_password_hash(str(password))

    try:
        res = supabase.table('users').insert({
            'email': email,
            'password_hash': hashed_password,
            'name': name
        }).execute()

        if res.data and len(res.data) > 0:
            user = cast(dict, res.data[0])
            session['user_id'] = user.get('id')
            session['user_name'] = user.get('name')
            return jsonify({'message': 'Registrasi berhasil', 'user': {'name': user.get('name')}}), 200
    except Exception as e:
        return jsonify({'error': f'Gagal mendaftar: {str(e)}'}), 400

    return jsonify({'error': 'Gagal mendaftar'}), 500

@app.route('/api/auth/login', methods=['POST'])
def login():
    if not supabase:
        return jsonify({'error': 'Koneksi database Supabase belum terkonfigurasi.'}), 500

    data = request.json or {}
    email = data.get('email')
    password = data.get('password')

    try:
        res = supabase.table('users').select('*').eq('email', email).execute()
        if res.data and len(res.data) > 0:
            user = cast(dict, res.data[0])
            db_password = str(user.get('password_hash') or '')
            req_password = str(password or '')
            if check_password_hash(db_password, req_password):
                session['user_id'] = user.get('id')
                session['user_name'] = user.get('name')
                return jsonify({'message': 'Login berhasil', 'user': {'name': user.get('name')}}), 200
        return jsonify({'error': 'Email atau kata sandi salah'}), 401
    except Exception as e:
        return jsonify({'error': f'Server error: {str(e)}'}), 500

@app.route('/api/auth/me', methods=['GET'])
def current_user():
    if 'user_id' in session:
        return jsonify({
            'authenticated': True,
            'user': {'id': session['user_id'], 'name': session['user_name']}
        })
    return jsonify({'authenticated': False})

@app.route('/api/auth/logout', methods=['POST'])
def logout():
    session.clear()
    return jsonify({'message': 'Berhasil keluar'}), 200

# --- ORDERAN / WORKSPACE ROUTES ---
@app.route('/api/orderan', methods=['GET'])
def get_orderan():
    if 'user_id' not in session:
        return jsonify({'error': 'Unauthorized'}), 401
    
    if not supabase:
        return jsonify({'error': 'Database belum terkonfigurasi'}), 500

    try:
        res = supabase.table('orderan').select('*').eq('user_id', session['user_id']).order('id', desc=True).execute()
        return jsonify(res.data), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/orderan', methods=['POST'])
def tambah_orderan():
    if 'user_id' not in session:
        return jsonify({'error': 'Unauthorized'}), 401
    
    if not supabase:
        return jsonify({'error': 'Database belum terkonfigurasi'}), 500

    data = request.json or {}
    try:
        budget_val = int(data.get('budget', 0))
        
        res = supabase.table('orderan').insert({
            'user_id': session['user_id'],
            'klien': data.get('klien', ''),
            'layanan': data.get('layanan', ''),
            'budget': budget_val,
            'status': 'Aktif'
        }).execute()
        
        return jsonify({'message': 'Berhasil disimpan', 'data': res.data}), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/orderan/<int:id>', methods=['PUT'])
def update_orderan(id):
    if 'user_id' not in session:
        return jsonify({'error': 'Unauthorized'}), 401
    
    if not supabase:
        return jsonify({'error': 'Database belum terkonfigurasi'}), 500

    try:
        res = supabase.table('orderan').update({'status': 'Selesai'}).eq('id', id).eq('user_id', session['user_id']).execute()
        return jsonify({'message': 'Berhasil diperbarui'}), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/orderan/<int:id>', methods=['DELETE'])
def hapus_orderan(id):
    if 'user_id' not in session:
        return jsonify({'error': 'Unauthorized'}), 401
    
    if not supabase:
        return jsonify({'error': 'Database belum terkonfigurasi'}), 500

    try:
        supabase.table('orderan').delete().eq('id', id).eq('user_id', session['user_id']).execute()
        return jsonify({'message': 'Berhasil dihapus'}), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    app.run(debug=True)