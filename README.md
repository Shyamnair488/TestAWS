# Flask Hello World: GitHub, Jenkins, Docker, Terraform, AWS

Pipeline: test, build image, push to Docker Hub, Terraform creates an EC2 server, smoke test.

## You need
- Docker on your computer
- GitHub, Docker Hub and AWS accounts
- A default VPC in your AWS region (new accounts have one)

**Cost:** the EC2 server and public IP can be billed. Run `destroy` when you finish.

## 1. Run locally
    docker build -t flask-hello .
    docker run --rm -p 5000:5000 flask-hello
Open http://localhost:5000

## 2. Create the Terraform state bucket (once)
The name must be unique across all of AWS.

    aws s3 mb s3://YOUR-BUCKET-NAME --region ap-south-1
    aws s3api put-bucket-versioning --bucket YOUR-BUCKET-NAME --versioning-configuration Status=Enabled

Or create it in the AWS console. Then edit `TF_STATE_BUCKET` (and `AWS_REGION`
if needed) in `Jenkinsfile`.

## 3. Push to GitHub
Create an empty repository, then:

    git init
    git add .
    git commit -m "Initial commit"
    git branch -M main
    git remote add origin https://github.com/YOUR-USER/flask-hello.git
    git push -u origin main

## 4. Start Jenkins
Run from the project folder:

    docker build -t my-jenkins jenkins/
    GID=$(docker run --rm -v /var/run/docker.sock:/s alpine stat -c %g /s)
    docker run -d --name jenkins -p 8080:8080 \
      -v jenkins_home:/var/jenkins_home \
      -v /var/run/docker.sock:/var/run/docker.sock \
      --group-add "$GID" my-jenkins
    docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword

In zsh (macOS), use a variable name other than `GID`, such as `SOCK_GID`.
Open http://localhost:8080, paste the password, choose "Install suggested plugins".

Access to the Docker socket gives Jenkins control of your machine. Use this
setup for learning, and do not expose it to the internet.

## 5. Add credentials
Manage Jenkins > Credentials > System > Global > Add Credentials

| ID                      | Kind                   | Value |
|-------------------------|------------------------|-------|
| `dockerhub-creds`       | Username with password | Docker Hub username and access token (read and write) |
| `aws-access-key-id`     | Secret text            | AWS access key ID |
| `aws-secret-access-key` | Secret text            | AWS secret access key |

The IAM user needs EC2 access, S3 access to the state bucket, and
`ssm:GetParameter`. Never commit keys to GitHub.

The `flask-hello` repository on Docker Hub must be **public**, because the EC2
server pulls it without logging in.

## 6. Create the pipeline
New Item > Pipeline > "Pipeline script from SCM" > Git.
Enter your repository URL, set the branch to `*/main`, keep script path
`Jenkinsfile`, then Save and Build Now. A private repository also needs a
GitHub token credential.

To build automatically on push, enable "Poll SCM" with `H/2 * * * *`.

The console output ends with `Live at http://<ip>`.

## Remove everything
Build with Parameters > ACTION = `destroy` (available after the first run).
The state bucket and Docker Hub images remain; delete them by hand.

## Notes
- Each deploy replaces the server, so expect a few minutes of downtime.
- The site is HTTP only.
- If the smoke test fails, check the EC2 system log in the AWS console.
