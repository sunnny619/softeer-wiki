# W1M2: VM에 MySQL 설치하고 Jupyter에서 CRUD 하기

UTM으로 만든 Ubuntu Server에 MySQL을 설치하고, 호스트 PC의 Jupyter Notebook에서 원격으로 접속해 CRUD와 트랜잭션을 실습했다.

|파일|내용|
|---|---|
|W1M2.ipynb|테이블 생성, CRUD, 트랜잭션 실습|
|.env.example|접속 정보 예시 (실제 비밀번호 제외)|

## 1. VM 환경 정보

|항목|값|확인 명령|
|---|---|---|
|호스트|macOS (Apple Silicon)||
|가상화 도구|UTM||
|게스트 OS|Ubuntu Server 26.04.1 LTS (ARM64)|`cat /etc/os-release`|
|CPU|5코어|`nproc`|
|메모리|3.3GiB|`free -h`|
|디스크 (`/`)|30G 중 7.9G 사용 (28%)|`df -h`|
|IP 주소|192.168.64.2|`ip addr`|
|MySQL|8.4.13|`mysql --version`|

실행 결과 보기

`cat /etc/os-release`

```
PRETTY_NAME="Ubuntu 26.04.1 LTS"
NAME="Ubuntu"
VERSION_ID="26.04"
VERSION="26.04.1 LTS (Resolute Raccoon)"
VERSION_CODENAME=resolute
```

`nproc`

```
5
```

`free -h`

```
               total        used        free      shared  buff/cache   available
Mem:           3.3Gi       937Mi       1.3Gi       5.3Mi       1.3Gi       2.4Gi
Swap:          3.8Gi          0B       3.8Gi
```

`df -h` (디스크 파티션만 발췌)

```
Filesystem                         Size  Used Avail Use% Mounted on
/dev/mapper/ubuntu--vg-ubuntu--lv   30G  7.9G   21G  28% /
/dev/vda2                          2.0G  226M  1.6G  13% /boot
/dev/vda1                          1.1G  6.6M  1.1G   1% /boot/efi
```

`ip addr` (enp0s1의 IPv4만 발췌)

```
2: enp0s1: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc pfifo_fast state UP group default qlen 1000
    inet 192.168.64.2/24 metric 100 brd 192.168.64.255 scope global dynamic enp0s1
```

## 2. 네트워크 구성

```
Host PC (macOS)                       VM (Ubuntu Server, 192.168.64.2)
  터미널            ── ssh :22   ──>    OpenSSH
  Jupyter + PyMySQL ── TCP :3306 ──>    MySQL 8.4 / softeer DB
```

**UTM의 Shared Network(공유 네트워크, NAT 방식)** 를 사용했다.

- VM에서 인터넷이 되어 `apt`로 패키지를 설치할 수 있다.
- 호스트에서 VM의 IP로 바로 접속할 수 있어 포트포워딩이 필요 없다.
- 브리지 모드와 달리 VM이 공유기 네트워크에 직접 드러나지 않는다.

IP는 DHCP로 받으므로 바뀔 수 있다. 접속이 안 되면 `ip addr`로 다시 확인하고 `.env`의 `DB_HOST`를 고친다.

## 3. 설치와 설정에 사용한 명령어

### MySQL 설치

bash

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y mysql-server
mysql --version          # mysql  Ver 8.4.13-0ubuntu0.26.04.1 for Linux on aarch64 ((Ubuntu))
systemctl status mysql   # active (running)
```

### 보안 설정

bash

```bash
sudo mysql_secure_installation
```

비밀번호 검증 규칙을 켜고, 익명 사용자와 test DB를 지우고, root 원격 로그인을 막았다.

### DB와 사용자 생성

`sudo mysql`로 접속해 실행했다.

sql

```sql
CREATE DATABASE softeer;
CREATE USER 'softeer_user'@'192.168.64.%' IDENTIFIED BY '********';
GRANT ALL PRIVILEGES ON softeer.* TO 'softeer_user'@'192.168.64.%';
SHOW GRANTS FOR 'softeer_user'@'192.168.64.%';
```

```
GRANT USAGE ON *.* TO `softeer_user`@`192.168.64.%`
GRANT ALL PRIVILEGES ON `softeer`.* TO `softeer_user`@`192.168.64.%`
```

- 권한은 `softeer` DB에만 주었다.
- UTM 네트워크(`192.168.64.x`)에서 오는 접속만 허용했다.
- root 계정은 `localhost`에서만 접속할 수 있다.

### 원격 접속 허용

bash

```bash
sudo sed -i 's/^bind-address.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf
sudo systemctl restart mysql
sudo ss -tlnp | grep 3306
```

```
LISTEN 0      151          0.0.0.0:3306       0.0.0.0:*
```

기본값에서는 VM 안에서 오는 접속만 받으므로 `0.0.0.0`으로 바꿔 호스트에서도 접속할 수 있게 했다.

### 호스트에서 접속 확인

DBeaver에서 Host `192.168.64.2`, Port `3306`, Database `softeer`, Username `softeer_user`로 연결해 확인했다.

## 4. 노트북 실행 방법

bash

```bash
cp .env.example .env     # .env에 실제 접속 정보 입력
python3 -m venv .venv
source .venv/bin/activate
python -m pip install notebook
python -m notebook W1M2.ipynb
```

`.env`는 `.gitignore`에 넣어 저장소에 올리지 않는다.

## 5. 겪었던 문제와 해결 방법

### 설치 후 재부팅하면 설치 화면으로 돌아감

- **원인:** 설치용 ISO가 VM의 가상 CD 드라이브에 그대로 들어 있었다.
- **해결:** UTM에서 ISO를 꺼내고 다시 부팅했다.

### SSH 접속 시 `Permission denied`

- **원인:** VM 사용자의 비밀번호를 잘못 입력했다.
- **해결:** Ubuntu를 설치할 때 정한 비밀번호를 다시 입력해 접속했다.

### 사용자 생성 시 `ERROR 1819`

- **원인:** `mysql_secure_installation`에서 켠 비밀번호 검증 규칙보다 약한 비밀번호를 썼다.
- **해결:** 대문자, 소문자, 숫자, 특수문자를 모두 넣은 8자 이상의 비밀번호로 다시 만들었다.

### UTM 창에 명령어를 붙여넣을 수 없음

- **원인:** GUI가 없는 서버 버전이라 UTM의 클립보드 공유가 동작하지 않았다.
- **해결:** 호스트 터미널에서 `ssh`로 접속해 작업했다.

### 노트북에서 `KeyError: 'DB_HOST'`

- **원인:** 노트북이 `.env`에서 접속 정보를 읽지 못했다.
- **해결:** `.env`의 항목 이름과 저장 여부를 확인하고 셀을 다시 실행했다.

## 6. 배운 점

- **트랜잭션:** `rollback`은 아직 `commit`되지 않은 작업만 되돌린다. autocommit이 켜져 있으면 문장마다 바로 확정되어, 두 번째 INSERT가 실패해도 첫 번째는 남는다.
- **파라미터 바인딩:** SQL과 입력값을 구분해서, 입력값이 SQL 코드로 실행되는 SQL Injection을 막는다.
- **외래키:** 주문이 있는 회원은 바로 삭제할 수 없다. 주문 기록을 남기기 위해 삭제 대신 탈퇴 시각을 기록했다.